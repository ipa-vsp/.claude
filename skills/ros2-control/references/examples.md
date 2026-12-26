# ros2_control examples (Lyrical)

Built and run with mock hardware on `ros2_control` 6.10. On Jazzy,
compare with the installed headers first; see [migration.md](migration.md).

- [Hardware component](#hardware-component)
- [Controller](#controller)
- [Configuration and start-up](#configuration-and-start-up)

## Hardware component

The framework owns the interface storage. Look up the handles once in
`on_configure`; then `read` and `write` do no string work.

```cpp
// file: axis_system.cpp
#include <cmath>
#include <limits>
#include <string>
#include <vector>

#include "hardware_interface/system_interface.hpp"
#include "hardware_interface/types/hardware_interface_return_values.hpp"
#include "hardware_interface/types/hardware_interface_type_values.hpp"
#include "pluginlib/class_list_macros.hpp"
#include "rclcpp/rclcpp.hpp"
#include "rclcpp_lifecycle/state.hpp"

namespace example_hardware
{

class AxisSystem : public hardware_interface::SystemInterface
{
public:
  using CallbackReturn = hardware_interface::CallbackReturn;
  using return_type = hardware_interface::return_type;

  CallbackReturn on_init(
    const hardware_interface::HardwareComponentInterfaceParams & params) override
  {
    if (SystemInterface::on_init(params) != CallbackReturn::SUCCESS) {
      return CallbackReturn::ERROR;
    }
    if (info_.joints.empty()) {
      RCLCPP_ERROR(get_logger(), "no joints in the URDF");
      return CallbackReturn::ERROR;
    }
    return CallbackReturn::SUCCESS;
  }

  CallbackReturn on_configure(const rclcpp_lifecycle::State &) override
  {
    axes_.clear();
    for (const auto & joint : info_.joints) {
      const std::string key =
        joint.name + "/" + std::string(hardware_interface::HW_IF_POSITION);
      if (!has_state(key) || !has_command(key)) {
        RCLCPP_ERROR(get_logger(), "missing position interface: %s", key.c_str());
        return CallbackReturn::ERROR;
      }
      axes_.push_back({get_state_interface_handle(key), get_command_interface_handle(key)});
    }
    // Open the device connection here, not in read().
    return CallbackReturn::SUCCESS;
  }

  CallbackReturn on_activate(const rclcpp_lifecycle::State &) override
  {
    // Hold the measured position, so that activation does not cause a jump.
    for (auto & axis : axes_) {
      const double measured = axis.device_position;
      if (!axis.state->set_value(measured) || !axis.command->set_value(measured)) {
        return CallbackReturn::ERROR;
      }
    }
    return CallbackReturn::SUCCESS;
  }

  CallbackReturn on_deactivate(const rclcpp_lifecycle::State &) override
  {
    // Put the device in its safe state here (stop, brake, or hold).
    return CallbackReturn::SUCCESS;
  }

  return_type read(const rclcpp::Time &, const rclcpp::Duration &) override
  {
    for (auto & axis : axes_) {
      if (!axis.state->set_value(axis.device_position)) {
        return return_type::ERROR;
      }
    }
    return return_type::OK;
  }

  return_type write(const rclcpp::Time &, const rclcpp::Duration &) override
  {
    for (auto & axis : axes_) {
      const auto command = axis.command->get_optional<double>();
      if (!command || !std::isfinite(*command)) {
        return return_type::ERROR;
      }
      axis.device_position = *command;  // replace with the device write
    }
    return return_type::OK;
  }

private:
  struct Axis
  {
    hardware_interface::StateInterface::SharedPtr state;
    hardware_interface::CommandInterface::SharedPtr command;
    double device_position{0.0};
  };
  std::vector<Axis> axes_;
};

}  // namespace example_hardware

PLUGINLIB_EXPORT_CLASS(
  example_hardware::AxisSystem, hardware_interface::SystemInterface)
```

`set_value` and `get_optional` can fail because they do not wait for the lock.
Returning `ERROR` for one missed cycle is strict. A device that tolerates it can
keep the last command for a bounded number of cycles, then stop.

## Controller

Commands arrive in a subscription and reach `update` through a real-time box.
`try_get` never blocks. The controller stops when commands stop.

```cpp
// file: velocity_controller.cpp
#include <algorithm>
#include <chrono>
#include <cmath>
#include <exception>
#include <memory>
#include <string>

#include "controller_interface/controller_interface.hpp"
#include "pluginlib/class_list_macros.hpp"
#include "rclcpp/rclcpp.hpp"
#include "realtime_tools/realtime_thread_safe_box.hpp"
#include "std_msgs/msg/float64.hpp"

namespace example_controllers
{

class VelocityController : public controller_interface::ControllerInterface
{
public:
  using CallbackReturn = controller_interface::CallbackReturn;
  using return_type = controller_interface::return_type;
  using Config = controller_interface::InterfaceConfiguration;

  CallbackReturn on_init() override
  {
    // Undeclared parameters are not set from the YAML file, without a warning.
    // For more than a few parameters use generate_parameter_library.
    try {
      get_node()->declare_parameter("joint", "");
      get_node()->declare_parameter("max_velocity", 0.5);
      get_node()->declare_parameter("command_timeout_s", 0.2);
    } catch (const std::exception & e) {
      RCLCPP_ERROR(get_node()->get_logger(), "%s", e.what());
      return CallbackReturn::ERROR;
    }
    return CallbackReturn::SUCCESS;
  }

  Config command_interface_configuration() const override
  {
    return {controller_interface::interface_configuration_type::INDIVIDUAL,
      {joint_ + "/velocity"}};
  }

  Config state_interface_configuration() const override
  {
    return {controller_interface::interface_configuration_type::NONE, {}};
  }

  CallbackReturn on_configure(const rclcpp_lifecycle::State &) override
  {
    // Read here, so that reconfiguring picks up changed values.
    joint_ = get_node()->get_parameter("joint").as_string();
    max_velocity_ = get_node()->get_parameter("max_velocity").as_double();
    timeout_s_ = get_node()->get_parameter("command_timeout_s").as_double();
    // NaN and infinity would switch off the speed limit or the timeout.
    const auto valid = [](double v) {return std::isfinite(v) && v > 0.0;};
    if (joint_.empty() || !valid(max_velocity_) || !valid(timeout_s_)) {
      RCLCPP_ERROR(get_node()->get_logger(), "invalid parameters");
      return CallbackReturn::ERROR;
    }
    subscription_ = get_node()->create_subscription<std_msgs::msg::Float64>(
      "~/command", rclcpp::QoS(1),
      [this](const std_msgs::msg::Float64 & msg) {
        if (std::isfinite(msg.data)) {
          command_box_.set(Command{msg.data, Clock::now()});
        }
      });
    return CallbackReturn::SUCCESS;
  }

  CallbackReturn on_activate(const rclcpp_lifecycle::State &) override
  {
    command_ = Command{};      // forget commands from an earlier activation
    command_box_.set(command_);
    return CallbackReturn::SUCCESS;
  }

  CallbackReturn on_deactivate(const rclcpp_lifecycle::State &) override
  {
    // Not the real-time loop: one failed write here is an error to report.
    return command_interfaces_[0].set_value(0.0) ? CallbackReturn::SUCCESS :
           CallbackReturn::ERROR;
  }

  return_type update(const rclcpp::Time &, const rclcpp::Duration &) override
  {
    if (const auto latest = command_box_.try_get()) {
      command_ = *latest;
    }
    // Steady clock: ROS time can pause or jump back, and the old command would stay fresh.
    const std::chrono::duration<double> age = Clock::now() - command_.stamp;
    const bool fresh = command_.stamp != Clock::time_point{} && age.count() <= timeout_s_;
    const double velocity =
      fresh ? std::clamp(command_.velocity, -max_velocity_, max_velocity_) : 0.0;
    return command_interfaces_[0].set_value(velocity) ? return_type::OK : return_type::ERROR;
  }

private:
  using Clock = std::chrono::steady_clock;
  struct Command
  {
    double velocity{0.0};
    Clock::time_point stamp{};  // default: no command yet
  };

  std::string joint_;
  double max_velocity_{0.0};
  double timeout_s_{0.0};
  Command command_{};
  realtime_tools::RealtimeThreadSafeBox<Command> command_box_;
  rclcpp::Subscription<std_msgs::msg::Float64>::SharedPtr subscription_;
};

}  // namespace example_controllers

PLUGINLIB_EXPORT_CLASS(
  example_controllers::VelocityController, controller_interface::ControllerInterface)
```

## Configuration and start-up

```yaml
controller_manager:
  ros__parameters:
    update_rate: 500
    joint_state_broadcaster:
      type: joint_state_broadcaster/JointStateBroadcaster
    velocity_controller:
      type: example_controllers/VelocityController

velocity_controller:
  ros__parameters:
    joint: axis_joint
    max_velocity: 0.5
```

Start controllers with one spawner call, so that they activate together:

```bash
ros2 run controller_manager spawner joint_state_broadcaster velocity_controller \
  --param-file controllers.yaml --activate-as-group
ros2 control list_controllers
ros2 control list_hardware_components
```

Try new controllers first with `mock_components/GenericSystem` as the hardware
plugin.
