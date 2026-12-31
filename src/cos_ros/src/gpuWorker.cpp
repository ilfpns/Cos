#include "header/gpuWorker.hpp"
#include <exception>
#include <utility>
#include "header/exception.hpp"

gpuWorker::gpuWorker(const rclcpp::NodeOptions& options)
    : Node("gpuWorker", options) {
  config_.radius = declare_parameter<int>("radius", config_.radius);
  config_.streamCount = declare_parameter<int>("stream_count", config_.streamCount);
  config_.queueLimit = declare_parameter<int>("queue_limit", config_.queueLimit);

  pub_ = create_publisher<Image>("image_blur", imageQos());
  sub_ = create_subscription<Image>(
      "image_raw", imageQos().best_effort(), [this](Image::UniquePtr in) {
        callback(std::move(in));
      });
}

void gpuWorker::callback(Image::UniquePtr in) {
  bool bgr = in->encoding == "bgr8";
  if ((!bgr && in->encoding != "rgb8") || in->step != in->width * 3 ||
      in->data.size() != (size_t)in->step * in->height) {
    RCLCPP_WARN(get_logger(), "unsupported image: %ux%u %s", in->width,
                in->height, in->encoding.c_str());
    return;
  }

  if (worker_ && ((int)in->width != config_.width ||
                  (int)in->height != config_.height)) {
    RCLCPP_WARN(get_logger(), "image size changed: %ux%u", in->width,
                in->height);
    return;
  }

  recvTime_.add((now() - in->header.stamp).seconds() * 1000);
  uint64_t id = nextId_++;
  {
    std::lock_guard<std::mutex> lock(pendingMutex_);
    pending_[id] = {in->header, BlurTime::Clock::now()};
  }

  if (bgr) {
    for (size_t i = 0; i < in->data.size(); i += 3) {
      std::swap(in->data[i], in->data[i + 2]);
    }
  }

  try {
    if (!worker_) {
      config_.width = in->width;
      config_.height = in->height;
      worker_ = std::make_unique<BlurWorker>(
          config_, [this](uint64_t id, std::vector<uint8_t> image) {
            publishResult(id, std::move(image));
          });
    }
    worker_->push(id, std::move(in->data));
  } catch (const std::exception& e) {
    fail(get_logger(), std::string("blur failed: ") + e.what());
  }
}

void gpuWorker::publishResult(uint64_t id, std::vector<uint8_t> image) {
  Pending pending;
  {
    std::lock_guard<std::mutex> lock(pendingMutex_);
    pending = pending_.at(id);
    pending_.erase(pending_.begin(), pending_.upper_bound(id));
  }

  auto out = std::make_unique<Image>();
  out->header = pending.header;
  out->width = config_.width;
  out->height = config_.height;
  out->encoding = "mono8";
  out->step = config_.width;
  out->data = std::move(image);

  workTime_.add(pending.start, BlurTime::Clock::now());
  pub_->publish(std::move(out));
}
