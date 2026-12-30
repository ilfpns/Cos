#ifndef BLURTIME
#define BLURTIME

#include <algorithm>
#include <chrono>
#include <vector>
#include <rclcpp/rclcpp.hpp>

class BlurTime {
 public:
  using Clock = std::chrono::steady_clock;

  explicit BlurTime(rclcpp::Logger logger) : logger_(logger) {}

  void add(Clock::time_point start, Clock::time_point end) {
    times_.push_back(
        std::chrono::duration<double, std::milli>(end - start).count());
    if (times_.size() < 300) {
      return;
    }

    std::sort(times_.begin(), times_.end());
    RCLCPP_INFO(logger_, "blur p50 %.1f  p99 %.1f  max %.1f ms", times_[150],
                times_[297], times_.back());
    times_.clear();
  }

 private:
  rclcpp::Logger logger_;
  std::vector<double> times_;
};

#endif
