#ifndef IMAGEQOS
#define IMAGEQOS

#include <rclcpp/rclcpp.hpp>
#include <chrono>
#include <fstream>
#include <memory>
#include <string>
#include <sensor_msgs/msg/image.hpp>

inline rclcpp::QoS imageQos() {
  return rclcpp::QoS(rclcpp::KeepLast(2)).reliable();
}

#endif
