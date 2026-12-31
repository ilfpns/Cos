#include "header/camera.hpp"
#include <stdexcept>

Camera::Camera(const rclcpp::NodeOptions& options)
    : Node("CameraNode", options) {
  auto path = declare_parameter<std::string>("path", "input.rgb");
  file_.open(path, std::ios::binary);
  if (!file_) {
    throw std::runtime_error("cannot open " + path);
  }
  pub_ = create_publisher<Image>("image_raw", imageQos());
  auto period = declare_parameter<int>("period_ms", 33);
  timer_ = create_wall_timer(std::chrono::milliseconds(period), [this]() {
    onTimer();
  });
}

void Camera::onTimer() {
  auto msg = std::make_unique<Image>();
  msg->width = 1920;
  msg->height = 1080;
  msg->encoding = "rgb8";
  msg->step = msg->width * 3;
  msg->data.resize(msg->step * msg->height);

  if (!readFrame(msg->data)) {
    file_.clear();
    file_.seekg(0);
    if (!readFrame(msg->data)) {
      return;
    }
  }

  msg->header.frame_id = std::to_string(count_++);
  msg->header.stamp = now();
  pub_->publish(std::move(msg));
}

bool Camera::readFrame(std::vector<uint8_t>& data) {
  file_.read((char*)data.data(), data.size());
  return bool(file_);
}
