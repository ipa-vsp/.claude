# Communication

- [Interface files](#interface-files)
- [Service client that does not deadlock](#service-client-that-does-not-deadlock)
- [Action server with cancel](#action-server-with-cancel)
- [Synchronising topics](#synchronising-topics)
- [Large messages](#large-messages)

## Interface files

Put `.msg`, `.srv` and `.action` files in their own `<project>_interfaces`
package so that users do not build your nodes. Prefer an existing standard
message over a new one.

A service has one `---`, an action has two. Do not start the file with `---`.

```text
# srv/SetMode.srv
uint8 IDLE=0
uint8 RUN=1
uint8 mode
---
bool success
string message
```

```text
# action/MoveTo.action
float64 target_m
---
bool success
float64 final_error_m
---
float64 distance_remaining_m
```

Use SI units and put them in the name when they are not obvious. Use constants,
not free-form strings, for modes.

## Service client that does not deadlock

`future.get()` or `spin_until_future_complete()` inside a callback waits for the
executor that is running the callback. Send asynchronously and continue in a
second callback.

```cpp
// file: async_client.cpp
#include <chrono>
#include <memory>

#include "example_interfaces/srv/trigger.hpp"
#include "rclcpp/rclcpp.hpp"

class Requester : public rclcpp::Node
{
public:
  using Trigger = example_interfaces::srv::Trigger;

  Requester()
  : Node("requester"), client_(create_client<Trigger>("start"))
  {
    timer_ = create_wall_timer(std::chrono::seconds(1), [this] {tick();});
  }

private:
  void tick()
  {
    // Drop requests whose server died, or the client keeps them forever.
    client_->prune_requests_older_than(
      std::chrono::system_clock::now() - std::chrono::seconds(5));

    if (!client_->service_is_ready()) {
      RCLCPP_WARN_THROTTLE(get_logger(), *get_clock(), 5000, "waiting for 'start'");
      return;
    }
    client_->async_send_request(
      std::make_shared<Trigger::Request>(),
      [this](rclcpp::Client<Trigger>::SharedFuture future) {
        RCLCPP_INFO(get_logger(), "success: %d", future.get()->success);
      });
  }

  rclcpp::Client<Trigger>::SharedPtr client_;
  rclcpp::TimerBase::SharedPtr timer_;
};
```

## Action server with cancel

The goal must end in exactly one of `succeed`, `abort` or `canceled`, and the
loop must check for cancellation. Validate the goal before accepting it, and
decide what a second goal does (here: rejected).

```python
# file: count_server.py
"""Action server: long work, feedback, cancel and clean shutdown."""

import threading

import rclpy
from example_interfaces.action import Fibonacci
from rclpy.action import ActionServer, CancelResponse, GoalResponse
from rclpy.callback_groups import ReentrantCallbackGroup
from rclpy.executors import ExternalShutdownException, MultiThreadedExecutor
from rclpy.node import Node


class CountServer(Node):
    def __init__(self) -> None:
        super().__init__("count_server")
        self._lock = threading.Lock()
        self._busy = False
        self._server = ActionServer(
            self,
            Fibonacci,
            "count",
            execute_callback=self._execute,
            goal_callback=self._on_goal,
            cancel_callback=lambda _: CancelResponse.ACCEPT,
            # Cancel requests must be handled while _execute runs.
            callback_group=ReentrantCallbackGroup(),
        )

    def _on_goal(self, goal: Fibonacci.Goal) -> GoalResponse:
        with self._lock:
            if self._busy or not 0 < goal.order <= 40:
                return GoalResponse.REJECT
            self._busy = True
            return GoalResponse.ACCEPT

    def _execute(self, goal_handle) -> Fibonacci.Result:
        sequence = [0, 1]
        rate = self.create_rate(20)
        try:
            while len(sequence) <= goal_handle.request.order:
                if goal_handle.is_cancel_requested:
                    goal_handle.canceled()
                    return Fibonacci.Result(sequence=sequence)
                sequence.append(sequence[-1] + sequence[-2])
                goal_handle.publish_feedback(Fibonacci.Feedback(sequence=sequence))
                rate.sleep()
            goal_handle.succeed()
            return Fibonacci.Result(sequence=sequence)
        finally:
            self.destroy_rate(rate)
            with self._lock:
                self._busy = False


def main() -> None:
    try:
        with rclpy.init():
            executor = MultiThreadedExecutor()
            executor.add_node(CountServer())
            executor.spin()
    except (KeyboardInterrupt, ExternalShutdownException):
        pass


if __name__ == "__main__":
    main()
```

`with rclpy.init():` works from Jazzy. On Humble call `rclpy.init()` and
`rclpy.try_shutdown()`.

In C++, `handle_accepted` must return quickly. Run the work in a joined
`std::jthread` or a worker you own, not a detached thread, and stop it in the
destructor.

## Synchronising topics

Use the `.hpp` headers. The old `.h` headers of `message_filters` are gone in
Lyrical.

```cpp
// file: sync.cpp
#include <memory>

#include "message_filters/subscriber.hpp"
#include "message_filters/sync_policies/approximate_time.hpp"
#include "message_filters/synchronizer.hpp"
#include "rclcpp/rclcpp.hpp"
#include "sensor_msgs/msg/camera_info.hpp"
#include "sensor_msgs/msg/image.hpp"

class ImageSync : public rclcpp::Node
{
  using Image = sensor_msgs::msg::Image;
  using Info = sensor_msgs::msg::CameraInfo;
  using Policy = message_filters::sync_policies::ApproximateTime<Image, Info>;

public:
  ImageSync()
  : Node("image_sync"),
    image_(this, "image", rclcpp::SensorDataQoS()),
    info_(this, "camera_info", rclcpp::SensorDataQoS()),
    sync_(Policy(10), image_, info_)
  {
    sync_.registerCallback(&ImageSync::on_pair, this);
  }

private:
  void on_pair(const Image::ConstSharedPtr & image, const Info::ConstSharedPtr & info)
  {
    RCLCPP_DEBUG(get_logger(), "%ux%u, model %s",
      image->width, image->height, info->distortion_model.c_str());
  }

  message_filters::Subscriber<Image> image_;
  message_filters::Subscriber<Info> info_;
  message_filters::Synchronizer<Policy> sync_;
};
```

If the callback never fires, compare the stamps (`ros2 topic echo --field
header.stamp`) and the QoS before you increase the queue.

## Large messages

- Publish a `std::unique_ptr` and compose the nodes with
  `use_intra_process_comms` to avoid copies.
- Across processes on one machine, a middleware with shared memory helps. Check
  that it is active; do not assume it.
- Over Wi-Fi, use best effort, reduce the rate, or use compressed transports.
