---
name: ros2-development
description: Designs and implements ROS 2 packages in C++ or Python, covering nodes, components, lifecycle, topics, services, actions, QoS, parameters, launch files, TF2, bags, diagnostics and colcon builds. Use when creating or changing a ROS 2 node, interface, launch file or package, choosing between topic, service and action, debugging QoS, TF, executor or lifecycle problems, or porting between Humble, Jazzy, Kilted and Lyrical.
---

# ROS 2 Development

Targets Lyrical Luth (LTS, May 2026) and notes where Jazzy or Humble differ. For
controllers and hardware interfaces use `ros2-control`; for tests use
`ros2-testing`; for layering in general use `clean-architecture`.

## Before you write code

1. **Find the distribution**: `echo $ROS_DISTRO`, the Dockerfile, or CI. APIs
   differ; see [references/distributions.md](references/distributions.md).
2. **Read a neighbouring package** and match its layout, base classes and names.
3. **Check the installed header** (`/opt/ros/$ROS_DISTRO/include/...`) before you
   use an API you have not seen in this workspace.

## Decisions

| Question | Choose |
|---|---|
| Continuous data, many readers, a lost sample is fine | Topic |
| Quick request with one answer (well under a second) | Service |
| Long task, needs feedback or cancel | Action |
| Value set at startup or tuned by an operator | Parameter |
| Owns hardware, a socket, a large model or a file | Lifecycle node |
| Stateless transform or glue | Plain node |
| Large messages between nodes on one machine | Compose in one container with intra-process communication |
| Needs crash isolation, or has a different language | Separate process |

## Structure

Keep decisions in plain C++ or Python with no ROS headers. The node only
converts messages, reads parameters, sets QoS and manages lifecycle.

[assets/range_monitor](assets/range_monitor) is a complete package in this shape:
lifecycle component, ROS-free domain library, launch file, unit test and
end-to-end test. Copy it for a new C++ package and rename. On Humble, set C++17,
replace `std::span`, and drop `autostart`.

A small node does not need use-case classes, repositories or a base-node
framework. Add a port only when there is a second implementation or a test needs
a fake.

## Rules that prevent real bugs

**Parameters**
- Declare every parameter once, in the constructor. Declaring in `on_configure`
  throws the second time the node is configured.
- Never declare `use_sim_time`: the client library already does.
- Validate values and reject bad ones through the lifecycle result or a
  parameter callback. Put units in the name (`timeout_s`, `max_range_m`).

**QoS**

| Data | Reliability | Durability | Depth |
|---|---|---|---|
| Sensor streams | best effort | volatile | small (5) |
| Commands (velocity, joint) | reliable | **volatile** | 1 |
| State others must have (map, robot description) | reliable | transient local | 1 |
| Events | reliable | volatile | 10 or more |

- Never use transient local for motion commands. A node that joins late would
  receive an old command and act on it.
- A best-effort publisher never matches a reliable subscriber, and a volatile
  publisher never matches a transient-local subscriber. Check with
  `ros2 topic info -v`.
- Commands also need a timeout in the receiver: stop when none arrives.

**Time**
- Use `create_timer` with the node clock for behaviour that must follow
  simulation time. `create_wall_timer` ignores `/clock`.
- Use a steady clock for timeouts and measured durations.
- Copy the sensor's stamp to derived messages. Do not restamp with `now()`.

**Executors**
- A callback that blocks stops every other callback in its group. Never wait
  synchronously for a service or action result inside a callback; use the async
  call and a continuation, or a separate callback group with a multi-threaded
  executor.
- State shared by callbacks in different groups, or a reentrant group, needs a
  lock.
- A node belongs to one executor at a time.

**Lifecycle**
- Acquire in configure, enable output in activate, disable in deactivate, release
  in cleanup *and* shutdown. Each step must work when repeated.
- Subscriptions and timers still fire while the node is inactive. Check the state.
- Deactivate must leave actuators safe.

**Build**
- Link imported targets (`rclcpp::rclcpp`, `${std_msgs_TARGETS}`).
  `ament_target_dependencies()` was deprecated in Kilted and removed in Lyrical.
- Every `find_package` needs a matching `<depend>` in `package.xml`.
- Run `colcon` from the workspace root, never from `src/`.

## References

- [references/communication.md](references/communication.md): interface files, async
  service client, action server with cancel, message synchronisation
- [references/operations.md](references/operations.md): launch, TF2, bags,
  diagnostics, introspection commands
- [references/distributions.md](references/distributions.md): support dates, what
  changed per release, porting checklist
- [references/rust.md](references/rust.md): ROS 2 nodes in Rust with `rclrs`

## Before you finish

- [ ] Builds without warnings: `colcon build --packages-select <pkg>`
- [ ] Tests ran and the count is not zero: `colcon test-result --all`
- [ ] No ROS include in domain code
- [ ] QoS checked against the real peer, not only against your own node
- [ ] Launch file started once; parameters loaded (`ros2 param dump <node>`)
