// Adapter: parameters, QoS, message conversion and lifecycle. No decisions here.
#include <exception>
#include <memory>
#include <optional>

#include "range_monitor/range_filter.hpp"
#include "rclcpp/rclcpp.hpp"
#include "rclcpp_components/register_node_macro.hpp"
#include "rclcpp_lifecycle/lifecycle_node.hpp"
#include "sensor_msgs/msg/laser_scan.hpp"
#include "std_msgs/msg/float64.hpp"

namespace range_monitor
{

class RangeMonitorNode : public rclcpp_lifecycle::LifecycleNode
{
public:
  using CallbackReturn =
    rclcpp_lifecycle::node_interfaces::LifecycleNodeInterface::CallbackReturn;

  explicit RangeMonitorNode(const rclcpp::NodeOptions & options)
  : LifecycleNode("range_monitor", options)
  {
    // Declare once, here. Configure can run many times.
    // Do not declare use_sim_time: rclcpp already does.
    declare_parameter("min_range_m", 0.05);
    declare_parameter("max_range_m", 30.0);
  }

  CallbackReturn on_configure(const rclcpp_lifecycle::State &) override
  {
    try {
      filter_.emplace(
        get_parameter("min_range_m").as_double(),
        get_parameter("max_range_m").as_double());
    } catch (const std::exception & e) {
      RCLCPP_ERROR(get_logger(), "configure failed: %s", e.what());
      return CallbackReturn::FAILURE;
    }

    publisher_ = create_publisher<std_msgs::msg::Float64>("~/closest", rclcpp::QoS(10));
    subscription_ = create_subscription<sensor_msgs::msg::LaserScan>(
      "scan", rclcpp::SensorDataQoS(),
      [this](const sensor_msgs::msg::LaserScan & msg) {on_scan(msg);});
    return CallbackReturn::SUCCESS;
  }

  CallbackReturn on_cleanup(const rclcpp_lifecycle::State &) override
  {
    release();
    return CallbackReturn::SUCCESS;
  }

  CallbackReturn on_shutdown(const rclcpp_lifecycle::State &) override
  {
    release();
    return CallbackReturn::SUCCESS;
  }

private:
  void on_scan(const sensor_msgs::msg::LaserScan & msg)
  {
    // Subscriptions are not managed: they still fire while inactive.
    if (!publisher_->is_activated()) {
      return;
    }
    const auto closest = filter_->closest(msg.ranges);
    if (!closest) {
      RCLCPP_WARN_THROTTLE(get_logger(), *get_clock(), 5000, "no valid range in scan");
      return;
    }
    std_msgs::msg::Float64 out;
    out.data = *closest;
    publisher_->publish(out);
  }

  void release()
  {
    subscription_.reset();
    publisher_.reset();
    filter_.reset();
  }

  std::optional<RangeFilter> filter_;
  rclcpp_lifecycle::LifecyclePublisher<std_msgs::msg::Float64>::SharedPtr publisher_;
  rclcpp::Subscription<sensor_msgs::msg::LaserScan>::SharedPtr subscription_;
};

}  // namespace range_monitor

RCLCPP_COMPONENTS_REGISTER_NODE(range_monitor::RangeMonitorNode)
