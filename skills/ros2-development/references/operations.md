# Launch, TF2, bags, diagnostics

- [Launch](#launch)
- [TF2](#tf2)
- [Bags](#bags)
- [Diagnostics](#diagnostics)
- [Find out what is wrong](#find-out-what-is-wrong)

## Launch

- Every launch file that others include takes `namespace`, `params_file` and
  `use_sim_time` as arguments.
- Keep values in YAML and structure in launch. Use `/**:` as the key so that
  parameters survive a namespace or a renamed node.
- Resolve files with `FindPackageShare` and `PathJoinSubstitution`. Never use an
  absolute path or a path relative to the current directory.
- Start things when their condition is met (`OnProcessStart`,
  `OnStateTransition`, `OnProcessExit`), not after a `TimerAction` delay.
- Lifecycle nodes: `LifecycleNode(..., autostart=True)` configures and activates
  the node (Jazzy and newer). With several dependent nodes use a manager, such as
  the one from Nav2.
- Use `OpaqueFunction` only when a value must be known as a Python string. It hides
  the structure from tools.

Composition, with a container that several nodes share:

```python
# file: compose.launch.py
from launch import LaunchDescription
from launch_ros.actions import ComposableNodeContainer
from launch_ros.descriptions import ComposableNode


def generate_launch_description() -> LaunchDescription:
    return LaunchDescription(
        [
            ComposableNodeContainer(
                name="perception",
                namespace="",
                package="rclcpp_components",
                executable="component_container",
                # Lyrical. Older: executable="component_container_mt".
                arguments=["--executor-type", "events-cbg"],
                composable_node_descriptions=[
                    ComposableNode(
                        package="range_monitor",
                        plugin="range_monitor::RangeMonitorNode",
                        name="range_monitor",
                        extra_arguments=[{"use_intra_process_comms": True}],
                    ),
                ],
                output="screen",
            )
        ]
    )
```

## TF2

- Frame tree for mobile robots: `map → odom → base_link → sensors` (REP 105). Each
  frame has exactly one parent and one publisher.
- Look up at the **stamp of the data**, not at `now()`. Use time zero ("latest")
  only for display or slowly moving frames.
- Fixed frames go in the URDF through `robot_state_publisher`, or in a static
  broadcaster. Do not publish them in a timer.
- `lookup_transform(target, source, time)` returns the transform that takes a
  point in `source` to `target`.
- A lookup can fail at any time. Catch it, warn with throttling, and decide what
  the node does without the transform.
- Do not wait for a transform inside a callback in a single-threaded executor. Use
  a `tf2_ros::MessageFilter`, or skip the message.

```cpp
// file: to_base.cpp
#include <optional>
#include <string>

#include "geometry_msgs/msg/point_stamped.hpp"
#include "rclcpp/rclcpp.hpp"
#include "tf2/exceptions.hpp"
#include "tf2_geometry_msgs/tf2_geometry_msgs.hpp"
#include "tf2_ros/buffer.hpp"
#include "tf2_ros/transform_listener.hpp"

class ToBase : public rclcpp::Node
{
public:
  ToBase()
  : Node("to_base"), buffer_(get_clock()), listener_(buffer_) {}

  std::optional<geometry_msgs::msg::PointStamped> to_base(
    const geometry_msgs::msg::PointStamped & in)
  {
    try {
      // Uses in.header.stamp and in.header.frame_id.
      return buffer_.transform(in, "base_link");
    } catch (const tf2::TransformException & e) {
      RCLCPP_WARN_THROTTLE(get_logger(), *get_clock(), 2000, "%s", e.what());
      return std::nullopt;
    }
  }

private:
  tf2_ros::Buffer buffer_;
  tf2_ros::TransformListener listener_;
};
```

## Bags

MCAP is the default storage format since Iron. Use the command line first; write
code only for a trigger or a filter.

```bash
ros2 bag record --topics /scan /tf /tf_static /odom -o run_01
ros2 bag record --all-topics --max-bag-size 2000000000 --storage-preset-profile zstd_fast
ros2 bag record --all-actions --all-services    # Kilted and newer
ros2 bag info run_01
ros2 bag play run_01 --clock 100 --topics /scan # run your nodes with use_sim_time
```

- Always record `/tf` and `/tf_static`.
- Services and actions are recorded only if introspection is enabled on them.
- Check for lost messages at the end of a recording. Raise `--max-cache-size` or
  write to a faster disk.

Read a bag in Python:

```python
# file: read_bag.py
"""Yield (topic, stamp_ns, message) for the given topics of a bag."""

from collections.abc import Iterator
from typing import Any

import rosbag2_py
from rclpy.serialization import deserialize_message
from rosidl_runtime_py.utilities import get_message


def read(uri: str, topics: list[str]) -> Iterator[tuple[str, int, Any]]:
    reader = rosbag2_py.SequentialReader()
    reader.open(
        rosbag2_py.StorageOptions(uri=uri),  # storage type is detected
        rosbag2_py.ConverterOptions("", ""),
    )
    types = {t.name: get_message(t.type) for t in reader.get_all_topics_and_types()}
    reader.set_filter(rosbag2_py.StorageFilter(topics=topics))
    while reader.has_next():
        topic, data, stamp = reader.read_next()
        yield topic, stamp, deserialize_message(data, types[topic])
```

## Diagnostics

Publish health on `/diagnostics` with `diagnostic_updater`. Say what is wrong and
which value shows it. OK, WARN (degraded, still works), ERROR (does not work),
STALE (no data).

`FrequencyStatusParam` stores **pointers**. The two limits must be members that
live as long as the updater; passing the address of a local variable or a
constructor argument reads freed memory.

```cpp
// file: health.cpp
#include "diagnostic_updater/diagnostic_updater.hpp"
#include "diagnostic_updater/update_functions.hpp"
#include "rclcpp/rclcpp.hpp"

class Driver : public rclcpp::Node
{
public:
  Driver()
  : Node("driver"), updater_(this)
  {
    updater_.setHardwareID("lidar-front");
    updater_.add(frequency_);
    updater_.add("temperature", this, &Driver::check_temperature);
  }

  void on_data() {frequency_.tick();}

private:
  void check_temperature(diagnostic_updater::DiagnosticStatusWrapper & status)
  {
    using diagnostic_msgs::msg::DiagnosticStatus;
    status.add("temperature_c", temperature_c_);
    if (temperature_c_ > 80.0) {
      status.summary(DiagnosticStatus::ERROR, "too hot");
    } else {
      status.summary(DiagnosticStatus::OK, "ok");
    }
  }

  double temperature_c_{25.0};
  // Declared before frequency_, which keeps their addresses.
  double min_hz_{9.0};
  double max_hz_{11.0};
  diagnostic_updater::FrequencyStatus frequency_{
    diagnostic_updater::FrequencyStatusParam(&min_hz_, &max_hz_, 0.1, 10)};
  diagnostic_updater::Updater updater_;
};
```

## Find out what is wrong

| Symptom | First command | Usual cause |
|---|---|---|
| Subscriber gets nothing | `ros2 topic info -v /t` | QoS mismatch, wrong name or namespace |
| Nodes do not see each other | `printenv \| grep -E 'ROS_\|RMW'` | Different domain ID, RMW or discovery range |
| Node is up but silent | `ros2 lifecycle get /n` | Still unconfigured or inactive |
| Parameter has its default value | `ros2 param dump /n` | YAML key does not match the node name |
| TF "extrapolation" error | `ros2 run tf2_ros tf2_echo a b` | Clock mismatch, late publisher |
| Service call hangs | `ros2 service info /s` | Blocking call inside a callback |
| Goal is rejected | server log, `ros2 action info /a` | Goal callback refuses it |
| Plugin not found | `ros2 pkg prefix <pkg>`, plugin XML | Not exported, or overlay not sourced |
| Works alone, fails in a test | — | Race: something sleeps instead of waiting |

`ros2 doctor --report` shows the environment. `ros2 topic hz` and `bw` show the
flow; `ros2 topic delay` needs a header.
