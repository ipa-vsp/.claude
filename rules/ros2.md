---
paths:
  - "**/package.xml"
  - "**/*.launch.py"
  - "**/*.launch.xml"
  - "**/*.launch.yaml"
  - "**/launch/**"
  - "**/*.msg"
  - "**/*.srv"
  - "**/*.action"
  - "**/*.urdf"
  - "**/*.xacro"
  - "**/*_node.cpp"
  - "**/*_node.hpp"
  - "**/*_node.py"
  - "**/*_controller.cpp"
  - "**/*_hardware.cpp"
---

# ROS 2 rules

Details and examples: skills `ros2-development`, `ros2-control` and `ros2-testing`.

**Build**
- Run `colcon` only from the workspace root (the folder that contains `src/`). If `build/`,
  `install/` or `log/` appear inside `src/`, list them and check each one before you delete it:
  some packages have their own `build/` folder.
- `package.xml` and `CMakeLists.txt` list the same dependencies. Link imported targets, not
  `ament_target_dependencies()`.

**Nodes**
- Domain code does not import `rclpy`, `rclcpp` or any `*_msgs` package.
- Declare each parameter once, in the constructor. Never declare `use_sim_time`.
- Use a lifecycle node for anything that owns a device, socket or other resource.
- Never block in a callback.

**Communication**
- Sensor data: best effort. Commands: reliable and **volatile**, with a timeout in the receiver.
  State for late joiners: reliable and transient local. Never latch a motion command.
- Relative names in code; namespaces and remaps in launch. `snake_case` names, SI units, and a
  `frame_id` and stamp on spatial data (REP 103, REP 105).

**Robot**
- Fixed frames come from the URDF. Each frame has one parent and one publisher.
- Take limits, joint names and addresses from the robot description or configuration, never from a
  constant in the source.
- Mock hardware or simulation first. A person approves every command that moves a real robot.
