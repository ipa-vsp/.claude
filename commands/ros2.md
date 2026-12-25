---
description: Reference card for colcon, ros2 and rqt commands
---

# ROS 2 commands

Run `colcon` from the workspace root.

## Build System (colcon)

| Action              | Command                                     | Description                                                              |
| ------------------- | ------------------------------------------- | ------------------------------------------------------------------------ |
| **Build Workspace** | `colcon build --symlink-install`            | Build all packages with symlinks (allows python changes without rebuild) |
| **Build Package**   | `colcon build --packages-select <pkg_name>` | Build a specific package only                                            |
| **Build Up To**     | `colcon build --packages-up-to <pkg_name>`  | Build a package and its dependencies                                     |
| **Clean Package**   | `rm -rf build/<pkg_name> install/<pkg_name>` | Remove one package's artifacts, from the workspace root                  |
| **Test**            | `colcon test`                               | Run tests for all packages                                               |
| **Test Output**     | `colcon test-result --all`                  | Show test results                                                        |

## Environment

| Action             | Command                     | Description                  |
| ------------------ | --------------------------- | ---------------------------- |
| **Source Overlay** | `source install/setup.bash` | Source the workspace overlay |
| **Check Env**      | `printenv \| grep -E 'ROS_\|RMW'` | Check ROS environment variables |

## Introspection (ros2)

### Nodes

| Command                      | Description                                      |
| ---------------------------- | ------------------------------------------------ |
| `ros2 node list`             | List all running nodes                           |
| `ros2 node info <node_name>` | Show subscribers, publishers, services of a node |

### Topics

| Command                                | Description                                      |
| -------------------------------------- | ------------------------------------------------ |
| `ros2 topic list`                      | List all active topics                           |
| `ros2 topic echo <topic>`              | Print messages from a topic to screen            |
| `ros2 topic info -v <topic>`           | Show type, endpoints and their QoS               |
| `ros2 topic pub <topic> <type> <args>` | Publish a message manually                       |
| `ros2 topic hz <topic>`                | Check publishing frequency                       |
| `ros2 topic bw <topic>`                | Check bandwidth usage                            |

### Services

| Command                                     | Description             |
| ------------------------------------------- | ----------------------- |
| `ros2 service list`                         | List available services |
| `ros2 service call <service> <type> <args>` | Call a service manually |
| `ros2 service type <service>`               | Show service type       |
| `ros2 service info -v <service>`            | Show clients, servers and QoS (`-v`: Lyrical) |

### Actions

| Command                                        | Description            |
| ---------------------------------------------- | ---------------------- |
| `ros2 action list`                             | List available actions |
| `ros2 action send_goal -f <action> <type> <goal>` | Send a goal and show feedback |

### Lifecycle and ros2_control

| Command | Description |
| --- | --- |
| `ros2 lifecycle get <node>` | Show the state |
| `ros2 lifecycle set <node> activate` | Trigger a transition |
| `ros2 control list_controllers` | Show controllers and states |
| `ros2 control list_hardware_components` | Show hardware and states |

### Parameters

| Command                                 | Description                           |
| --------------------------------------- | ------------------------------------- |
| `ros2 param list`                       | List all parameters                   |
| `ros2 param get <node> <param>`         | Get a parameter value                 |
| `ros2 param set <node> <param> <value>` | Set a parameter value dynamically     |
| `ros2 param dump <node>`                | Dump all parameters of a node to YAML |

### Bags

| Command | Description |
| --- | --- |
| `ros2 bag record --topics <t1> <t2> -o <dir>` | Record topics |
| `ros2 bag info <dir>` | Show content |
| `ros2 bag play <dir> --clock 100` | Play and publish `/clock` |

## Tools

| Tool            | Command                          | Description                               |
| --------------- | -------------------------------- | ----------------------------------------- |
| **RQT Graph**   | `rqt_graph`                      | Visualize node and topic connections      |
| **RQT Console** | `rqt_console`                    | View log messages with filtering          |
| **TF Tree**     | `ros2 run tf2_tools view_frames` | Generate PDF of TF tree                   |
| **Doctor**      | `ros2 doctor`                    | Check for system issues/misconfigurations |
