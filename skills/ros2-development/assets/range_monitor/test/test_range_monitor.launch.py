"""End-to-end test: publish a scan and wait for the closest range."""

import time
import unittest

import launch
import launch_testing.actions
import launch_testing.asserts
import pytest
import rclpy
from launch.actions import IncludeLaunchDescription
from launch.launch_description_sources import PythonLaunchDescriptionSource
from launch.substitutions import PathJoinSubstitution
from launch_ros.substitutions import FindPackageShare
from rclpy.qos import qos_profile_sensor_data
from sensor_msgs.msg import LaserScan
from std_msgs.msg import Float64


@pytest.mark.launch_test
def generate_test_description() -> launch.LaunchDescription:
    launch_file = PathJoinSubstitution(
        [FindPackageShare("range_monitor"), "launch", "range_monitor.launch.py"]
    )
    return launch.LaunchDescription(
        [
            IncludeLaunchDescription(PythonLaunchDescriptionSource(launch_file)),
            launch_testing.actions.ReadyToTest(),
        ]
    )


class TestRangeMonitor(unittest.TestCase):
    def setUp(self) -> None:
        rclpy.init()
        self.node = rclpy.create_node("range_monitor_test")

    def tearDown(self) -> None:
        self.node.destroy_node()
        rclpy.shutdown()

    def test_publishes_closest_range(self) -> None:
        received: list[float] = []
        self.node.create_subscription(
            Float64, "/range_monitor/closest", lambda m: received.append(m.data), 10
        )
        publisher = self.node.create_publisher(
            LaserScan, "/scan", qos_profile_sensor_data
        )

        # Discovery and activation take unknown time. Publish until the result
        # arrives or the deadline passes: never sleep and publish once.
        deadline = time.monotonic() + 20.0
        while not received and time.monotonic() < deadline:
            publisher.publish(LaserScan(ranges=[3.0, 1.5, 2.0]))
            rclpy.spin_once(self.node, timeout_sec=0.1)

        self.assertTrue(received, "no message on /range_monitor/closest within 20 s")
        self.assertAlmostEqual(received[0], 1.5, places=5)


@launch_testing.post_shutdown_test()
class TestShutdown(unittest.TestCase):
    def test_exit_codes(self, proc_info) -> None:
        launch_testing.asserts.assertExitCodes(proc_info)
