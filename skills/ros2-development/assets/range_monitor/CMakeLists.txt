cmake_minimum_required(VERSION 3.22)
project(range_monitor LANGUAGES CXX)

if(NOT CMAKE_CXX_STANDARD)
  set(CMAKE_CXX_STANDARD 20)  # Lyrical needs C++20; use 17 on Humble and Jazzy
  set(CMAKE_CXX_STANDARD_REQUIRED ON)
endif()
if(CMAKE_CXX_COMPILER_ID MATCHES "GNU|Clang")
  add_compile_options(-Wall -Wextra -Wpedantic)
endif()

find_package(ament_cmake REQUIRED)
find_package(rclcpp REQUIRED)
find_package(rclcpp_components REQUIRED)
find_package(rclcpp_lifecycle REQUIRED)
find_package(sensor_msgs REQUIRED)
find_package(std_msgs REQUIRED)

# Domain: no ROS dependency, so a wrong include fails to compile.
add_library(${PROJECT_NAME}_domain INTERFACE)
target_include_directories(${PROJECT_NAME}_domain INTERFACE
  $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/include>
  $<INSTALL_INTERFACE:include/${PROJECT_NAME}>)

# Adapter: the ROS 2 component. ament_target_dependencies() is gone in Lyrical;
# link imported targets instead (works on Humble and newer).
add_library(${PROJECT_NAME}_component SHARED src/range_monitor_node.cpp)
target_link_libraries(${PROJECT_NAME}_component
  PUBLIC
    ${PROJECT_NAME}_domain
    rclcpp::rclcpp
    rclcpp_lifecycle::rclcpp_lifecycle
    ${sensor_msgs_TARGETS}
    ${std_msgs_TARGETS}
  PRIVATE
    rclcpp_components::component)
rclcpp_components_register_node(${PROJECT_NAME}_component
  PLUGIN "range_monitor::RangeMonitorNode"
  EXECUTABLE range_monitor_node)

install(DIRECTORY include/ DESTINATION include/${PROJECT_NAME})
install(DIRECTORY launch config DESTINATION share/${PROJECT_NAME})
install(TARGETS ${PROJECT_NAME}_domain ${PROJECT_NAME}_component
  EXPORT export_${PROJECT_NAME}
  ARCHIVE DESTINATION lib
  LIBRARY DESTINATION lib
  RUNTIME DESTINATION bin)

if(BUILD_TESTING)
  find_package(ament_cmake_gtest REQUIRED)
  ament_add_gtest(test_range_filter test/test_range_filter.cpp)
  target_link_libraries(test_range_filter ${PROJECT_NAME}_domain)

  find_package(launch_testing_ament_cmake REQUIRED)
  add_launch_test(test/test_range_monitor.launch.py)
endif()

ament_export_targets(export_${PROJECT_NAME} HAS_LIBRARY_TARGET)
ament_export_dependencies(rclcpp rclcpp_components rclcpp_lifecycle sensor_msgs std_msgs)
ament_package()
