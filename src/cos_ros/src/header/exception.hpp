#ifndef EXCEPTION
#define EXCEPTION

#include <functional>
#include <string>
#include <rclcpp/rclcpp.hpp>

void fail(const rclcpp::Logger& logger, const std::string& message);
int runNode(int argc, char** argv, const std::function<void()>& run);

#endif
