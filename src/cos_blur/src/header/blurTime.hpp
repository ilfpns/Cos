#ifndef BLURTIME
#define BLURTIME

#include <algorithm>
#include <chrono>
#include <string>
#include <vector>
#include <rclcpp/rclcpp.hpp>

class BlurTime {
 public:
  using Clock = std::chrono::steady_clock;

  explicit BlurTime(rclcpp::Logger logger, std::string name = "blur")
      : logger_(logger), name_(name) {}

  void add(Clock::time_point start, Clock::time_point end) {
    add(std::chrono::duration<double, std::milli>(end - start).count());
  }

  void add(double ms) {
    times_.push_back(ms);
    if (times_.size() < 300) {
      return;
    }

    std::sort(times_.begin(), times_.end());
    RCLCPP_INFO(logger_, "%s p50 %.1f  p99 %.1f  max %.1f ms", name_.c_str(),
                times_[150], times_[297], times_.back());
    times_.clear();
  }

 private:
  rclcpp::Logger logger_;
  std::string name_;
  std::vector<double> times_;
};

#endif
