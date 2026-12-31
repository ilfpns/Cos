#include "header/measure.hpp"
#include <algorithm>
#include <functional>
#include <string>

measure::measure() : Node("measureNode") {
  sub_ = create_subscription<Image>(
      "image_blur", imageQos(),
      std::bind(&measure::callback, this, std::placeholders::_1));
}

void measure::callback(const Image& in) {
  rclcpp::Time arrival = now();
  double ms = (arrival - in.header.stamp).seconds() * 1000;
  int id = std::stoi(in.header.frame_id);

  if (latency_.empty()) {
    begin_ = arrival;
  }
  if (last_ >= 0 && id > last_) {
    drops_ += id - last_ - 1;
  }
  last_ = id;

  latency_.push_back(ms);
  if (latency_.size() < 300) {
    return;
  }

  double fps = (latency_.size() - 1) / (arrival - begin_).seconds();
  std::sort(latency_.begin(), latency_.end());
  RCLCPP_INFO(get_logger(),
              "p50 %.1f  p99 %.1f  max %.1f ms  fps %.1f  drops %d",
              latency_[150], latency_[297], latency_.back(), fps, drops_);
  latency_.clear();
  drops_ = 0;
}
