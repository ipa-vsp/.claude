---
name: ros2-testing
description: Tests ROS 2 packages at unit, node and launch level with gtest, pytest, launch_testing and colcon test, without sleeps or flaky timing. Use when adding or fixing ROS 2 tests, when a test passes alone but fails under colcon test or CI, or when a package needs its test setup in CMakeLists.txt, setup.py or package.xml.
---

# ROS 2 Testing

For the test frameworks themselves use `cpp-development`, `python-development` or
`rust-testing`. This skill covers what ROS 2 adds.

## Pick the cheapest level that can fail

| Level | Tests | Needs ROS running | Share |
|---|---|---|---|
| Unit | Domain logic, conversions | No | Most |
| Node | Parameters, lifecycle, callbacks in one process | Yes, no other process | Some |
| Launch | Real processes, names, QoS, shutdown | Yes | Few: one per main path |

If a rule can only be tested with a running graph, it is in the wrong layer. Move
it out of the node first.

A complete, working setup of unit and launch tests is in
`../ros2-development/assets/range_monitor` (`CMakeLists.txt`, `package.xml`,
`test/`). Copy from there.

## Rules

1. **Wait for a condition with a deadline. Never `sleep(N)`.** Discovery takes an
   unknown time. A message published once before discovery is lost.
2. **For a topic**: publish in a loop until the reply arrives or the deadline
   passes, or first wait until the subscription count is above zero.
3. **For a service or action**: `wait_for_service(timeout)` or
   `wait_for_server(timeout)`, and assert the result of the wait.
4. **`ReadyToTest()` means that launch has started the processes**, not that nodes
   are ready.
5. **Isolate the graph.** Tests that run in parallel share a network. Use a unique
   `ROS_DOMAIN_ID` or the `rmw_test_fixture` (Kilted and newer), and
   `ROS_AUTOMATIC_DISCOVERY_RANGE=LOCALHOST` in CI.
6. **Use a steady clock for deadlines**, not ROS time: `/clock` may not run.
7. **Clean up even on failure**: destroy the node, stop the executor, shut down.
8. **Use a small rate and a generous deadline**. A test that passes stops early.

## Node test in Python

One process, both nodes in one executor. No launch file needed.

```python
# file: test_node.py
"""Node-level test: the node under test and the test share one executor."""

import time
from collections.abc import Callable, Iterator

import pytest
import rclpy
from rclpy.executors import SingleThreadedExecutor
from rclpy.node import Node
from std_msgs.msg import Float64


class Doubler(Node):
    """Stands for your node; import the real one instead."""

    def __init__(self) -> None:
        super().__init__("doubler")
        self._pub = self.create_publisher(Float64, "out", 10)
        self.create_subscription(Float64, "in", self._on_input, 10)

    def _on_input(self, msg: Float64) -> None:
        self._pub.publish(Float64(data=2.0 * msg.data))


def spin_until(
    executor: SingleThreadedExecutor,
    done: Callable[[], bool],
    timeout_s: float = 10.0,
    each_cycle: Callable[[], None] = lambda: None,
) -> bool:
    deadline = time.monotonic() + timeout_s
    while not done() and time.monotonic() < deadline:
        each_cycle()
        executor.spin_once(timeout_sec=0.05)
    return done()


@pytest.fixture
def ros() -> Iterator[tuple[Node, SingleThreadedExecutor]]:
    rclpy.init()
    probe, under_test = rclpy.create_node("probe"), Doubler()
    executor = SingleThreadedExecutor()
    executor.add_node(probe)
    executor.add_node(under_test)
    yield probe, executor
    executor.shutdown()
    under_test.destroy_node()
    probe.destroy_node()
    rclpy.shutdown()


def test_doubles_input(ros: tuple[Node, SingleThreadedExecutor]) -> None:
    probe, executor = ros
    received: list[float] = []
    probe.create_subscription(Float64, "out", lambda m: received.append(m.data), 10)
    publisher = probe.create_publisher(Float64, "in", 10)

    assert spin_until(
        executor,
        done=lambda: bool(received),
        each_cycle=lambda: publisher.publish(Float64(data=21.0)),
    ), "no message on 'out'"
    assert received[0] == pytest.approx(42.0)
```

In C++, call `executor.spin_until_future_complete(future, timeout)` or loop on
`spin_some()` with a steady-clock deadline. For lifecycle nodes call
`node->configure()` and `node->activate()` directly and check
`node->get_current_state().id()`.

## What to cover beyond the main path

- Lifecycle: bad parameter makes configure fail; configure → activate → deactivate
  → cleanup → configure again works; no output while inactive.
- Actions: goal rejected, cancelled, aborted, and a second goal while busy.
- Input that stops: the node goes to its safe output after the timeout.
- Bad input: NaN, empty arrays, wrong frame.
- Shutdown: exit code is zero.

Hardware tests need a person's approval and a mock-hardware run first.

## Setup

C++: `ament_cmake_gtest` with `ament_add_gtest`, `launch_testing_ament_cmake` with
`add_launch_test`, all inside `if(BUILD_TESTING)`, with matching `<test_depend>`
entries.

Python (`ament_python`): put tests in `test/`, use
`extras_require={"test": ["pytest"]}` in `setup.py` (not the old
`tests_require`), and `<test_depend>python3-pytest</test_depend>`.

## Run and check

```bash
colcon build --packages-select <pkg>
colcon test --packages-select <pkg> --event-handlers console_direct+
colcon test-result --all --verbose
colcon test --packages-select <pkg> --ctest-args -R <name> --retest-until-fail 20
```

- A green `colcon test` with **zero tests** is not a pass. Read the count.
- `colcon test` returns zero even when tests fail; `colcon test-result` does not.
  CI must run both.
- Prove that a flaky test is fixed with `--retest-until-fail`, not with one run.
