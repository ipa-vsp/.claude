# ROS 2 distributions

Checked in December 2026. Confirm dates in the
[release list](https://docs.ros.org/en/rolling/Releases.html).

| Distribution | Released | End of life | Main Ubuntu | C++ |
|---|---|---|---|---|
| Humble (LTS) | May 2022 | May 2027 | 22.04 | 17 |
| Jazzy (LTS) | May 2024 | May 2029 | 24.04 | 17 |
| Kilted | May 2025 | ended Nov 2026 | 24.04 | 17 |
| Lyrical (LTS) | May 2026 | May 2031 | 26.04 | 20 |

Start new work on Lyrical, or on Jazzy when a dependency is not ready. Move off
Humble before May 2027.

## What you can use from which release

| Feature | From |
|---|---|
| MCAP as default bag format | Iron |
| `with rclpy.init():` | Jazzy |
| `LifecycleNode(autostart=True)` in launch | Jazzy |
| `rmw_zenoh_cpp`, fully supported | Kilted |
| `ros2 action echo`, action recording, `ros2 bag play -i` for several bags | Kilted |
| `EventsCBGExecutor`, `component_container --executor-type` | Lyrical |
| `rclpy.experimental.AsyncNode` (experimental) | Lyrical |
| `ros2 bag record --max-bag-files` | Lyrical |

The default middleware is still `rmw_fastrtps_cpp`. All nodes that talk to each
other must use the same `RMW_IMPLEMENTATION`.

## Porting checklist

From Humble or Jazzy to Lyrical:

- [ ] `ament_target_dependencies(t PUBLIC pkg)` → `target_link_libraries(t PUBLIC
      pkg::pkg)` or `${pkg_TARGETS}`
- [ ] C++20 as the standard
- [ ] `message_filters/*.h` → `*.hpp`; use `.hpp` for `tf2` and `tf2_ros` too
- [ ] `tests_require` in `setup.py` → `extras_require={"test": ["pytest"]}`
- [ ] No dependency on `action_tutorials_interfaces`; use `example_interfaces`
- [ ] Gazebo Classic is gone; use the Gazebo release paired with the distribution
- [ ] Controllers and hardware: see `ros2-control`, references/migration.md
- [ ] Build with `-Wdeprecated-declarations` visible and fix each warning

To support several distributions, prefer one branch per distribution. For a small
difference, test for the header with `__has_include(<x.hpp>)`.
