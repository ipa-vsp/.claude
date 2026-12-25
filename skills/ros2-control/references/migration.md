# ros2_control: Jazzy and Kilted to Lyrical

Checked against the released Lyrical packages (`ros2_control` 6.10). "Deprecated"
means it still compiles there with a warning; remove it now, because the
development branch has already dropped several of these.

## Hardware

| Old | New | In Lyrical |
|---|---|---|
| `on_init(const HardwareInfo &)` | `on_init(const HardwareComponentInterfaceParams &)` | only the new one |
| `export_state_interfaces()` with pointers to members | nothing: the framework creates them from the URDF; override `on_export_state_interfaces()` only for special cases | deprecated |
| `export_command_interfaces()` | the same, `on_export_command_interfaces()` | deprecated |
| Interfaces not in the URDF | `export_unlisted_state_interface_descriptions()` and `export_unlisted_command_interface_descriptions()` | available |
| Your own `std::vector<double> hw_states_` | `set_state` / `get_command`, or handles in the loop | available |

`set_state(name, value)` and `get_command(name)` wait for a lock and look up a
string. They are documented as not real-time safe. In `read` and `write` use the
handles; see [examples.md](examples.md).

## Controllers

| Old | New | In Lyrical |
|---|---|---|
| `interface.get_value()` | `interface.get_optional()` and check it | use the new one |
| `interface.set_value(x);` | the same, but check the result: it is `[[nodiscard]]` | required |
| `on_export_reference_interfaces()` | `on_export_reference_interfaces_list()` returning shared pointers | deprecated |
| `on_export_state_interfaces()` (chainable) | `on_export_state_interfaces_list()` | deprecated |
| `reference_interfaces_`, `state_interfaces_values_` | `get_optional()` / `set_value()` on the exported interfaces | still present, for compatibility |
| `init(name, urdf, rate, ns, options)` in tests | `init(ControllerInterfaceParams)` | deprecated |
| Hand-written `auto_declare` calls | `generate_parameter_library` | recommended |

## Behaviour changes to test

- Controller manager ROS arguments no longer reach the controllers. Pass remaps
  with the spawner's `--controller-ros-args`.
- The spawner has `--reconfigure` to clean up and configure a controller again.
- The default strictness for switching controllers is strict: one controller that
  cannot start makes the whole switch fail.
- Read the release notes for
  [ros2_control](https://control.ros.org/rolling/doc/ros2_control/doc/release_notes.html)
  and
  [ros2_controllers](https://control.ros.org/rolling/doc/ros2_controllers/doc/release_notes.html)
  for each controller you use, especially the trajectory controller's tolerances.
