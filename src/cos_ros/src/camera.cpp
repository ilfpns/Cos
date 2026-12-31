#include "header/camera.hpp"
#include <opencv2/imgproc.hpp>
#include <stdexcept>
#include "header/exception.hpp"

static void setImageSize(sensor_msgs::msg::Image& msg, int width, int height) {
  msg.width = width;
  msg.height = height;
  msg.encoding = "rgb8";
  msg.step = width * 3;
  msg.data.resize((size_t)msg.step * height);
}

Camera::Camera(const rclcpp::NodeOptions& options)
    : Node("CameraNode", options) {
  path_ = declare_parameter<std::string>("path", "input.rgb");
  width_ = declare_parameter<int>("width", 0);
  height_ = declare_parameter<int>("height", 0);
  if (width_ < 0 || height_ < 0 || (width_ == 0) != (height_ == 0)) {
    throw std::invalid_argument("width and height must both be set, or both be 0");
  }

  raw_ = path_.size() >= 4 && path_.substr(path_.size() - 4) == ".rgb";
  if (!open()) {
    throw std::runtime_error("cannot open " + path_);
  }

  pub_ = create_publisher<Image>("image_raw", imageQos());
  auto period = declare_parameter<int>("period_ms", 33);
  timer_ = create_wall_timer(std::chrono::milliseconds(period), [this]() {
    onTimer();
  });
}

bool Camera::open() {
  if (raw_) {
    file_.close();
    file_.clear();
    file_.open(path_, std::ios::binary);
    return file_.is_open();
  }

  if (path_.rfind("/dev/", 0) != 0) {
    return video_.open(path_);
  }

  if (!video_.open(path_, cv::CAP_V4L2)) {
    return false;
  }
  video_.set(cv::CAP_PROP_FOURCC, cv::VideoWriter::fourcc('M', 'J', 'P', 'G'));
  video_.set(cv::CAP_PROP_BUFFERSIZE, 1);
  if (width_ > 0) {
    video_.set(cv::CAP_PROP_FRAME_WIDTH, width_);
    video_.set(cv::CAP_PROP_FRAME_HEIGHT, height_);
  }
  return true;
}

void Camera::onTimer() {
  auto msg = std::make_unique<Image>();
  if (!readFrame(*msg) && !(open() && readFrame(*msg))) {
    fail(get_logger(), "cannot read a frame from " + path_);
    return;
  }

  msg->header.frame_id = std::to_string(count_++);
  msg->header.stamp = now();
  pub_->publish(std::move(msg));
}

bool Camera::readFrame(Image& msg) {
  return raw_ ? readRaw(msg) : readVideo(msg);
}

bool Camera::readRaw(Image& msg) {
  setImageSize(msg, width_ > 0 ? width_ : 1920, height_ > 0 ? height_ : 1080);
  file_.read((char*)msg.data.data(), msg.data.size());
  return bool(file_);
}

bool Camera::readVideo(Image& msg) {
  if (!video_.read(frame_) || frame_.empty()) {
    return false;
  }
  if (width_ > 0 && frame_.size() != cv::Size(width_, height_)) {
    cv::Mat resized;
    cv::resize(frame_, resized, cv::Size(width_, height_));
    frame_ = resized;
  }

  setImageSize(msg, frame_.cols, frame_.rows);
  cv::Mat out(frame_.rows, frame_.cols, CV_8UC3, msg.data.data(), msg.step);
  cv::cvtColor(frame_, out, cv::COLOR_BGR2RGB);
  return true;
}
