#include "header/exception.hpp"
#include <atomic>
#include <exception>

static std::atomic<bool> failed{false};

void fail(const rclcpp::Logger& logger, const std::string& message) {
  if (failed.exchange(true)) {
    return;
  }
  RCLCPP_FATAL(logger, "%s", message.c_str());
  rclcpp::shutdown();
}

int runNode(int argc, char** argv, const std::function<void()>& run) {
  try {
    rclcpp::init(argc, argv);
    run();
  } catch (const std::exception& e) {
    fail(rclcpp::get_logger("cos_blur"), e.what());
  }
  rclcpp::shutdown();
  return failed ? 1 : 0;
}
