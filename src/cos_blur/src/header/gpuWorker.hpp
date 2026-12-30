#ifndef GPUWORKER
#define GPUWORKER

#include <stdexcept>
#include "blurTime.hpp"
#include "imageQos.hpp"
#include "main.hpp"
#include "pipeline/framestream.hpp"

class gpuWorker : public rclcpp::Node {
 public:
  explicit gpuWorker(
      const rclcpp::NodeOptions& options = rclcpp::NodeOptions())
      : Node("gpuWorker", options) {
    cudaError_t error = cudaGetLastError();
    if (error != cudaSuccess) {
      throw std::runtime_error(cudaGetErrorString(error));
    }

    pub_ = create_publisher<Image>("image_blur", imageQos());
    sub_ = create_subscription<Image>(
        "image_raw", imageQos(), [this](Image::UniquePtr in) {
          callback(std::move(in));
        });
    worker_ = std::thread(&gpuWorker::cudaEngine, this);
  }

  ~gpuWorker() {
    {
      std::lock_guard<std::mutex> lock(subMutex);
      finished_ = true;
    }
    subReady.notify_one();
    worker_.join();
  }

 private:
  using Image = sensor_msgs::msg::Image;
  static constexpr size_t QUEUE_LIMIT = 2;

  void callback(Image::UniquePtr in) {
    if (in->width != WIDTH || in->height != HEIGHT || in->encoding != "rgb8" ||
        in->step != WIDTH * 3) {
      RCLCPP_WARN(get_logger(), "unsupported image: %ux%u %s", in->width,
                  in->height, in->encoding.c_str());
      return;
    }

    recvTime_.add((now() - in->header.stamp).seconds() * 1000);
    {
      std::lock_guard<std::mutex> lock(subMutex);
      if (subDataQueue.size() == QUEUE_LIMIT) {
        subDataQueue.pop();
      }
      subDataQueue.push(std::move(in));
    }
    subReady.notify_one();
  }

  void cudaEngine() {
    while (true) {
      std::unique_lock<std::mutex> lock(subMutex);
      if (subDataQueue.empty() && popped_ < pushed_) {
        lock.unlock();
        popOldest();
        continue;
      }

      subReady.wait(lock, [this]() {
        return !subDataQueue.empty() || finished_;
      });
      if (subDataQueue.empty()) {
        break;
      }

      Image::UniquePtr in = std::move(subDataQueue.front());
      subDataQueue.pop();
      lock.unlock();

      if (pushed_ - popped_ == STREAM_COUNT) {
        popOldest();
      }
      push(*in);
    }
  }

  void push(const Image& in) {
    int slot = pushed_ % STREAM_COUNT;
    headers_[slot] = in.header;
    waitTime_.add((now() - in.header.stamp).seconds() * 1000);
    starts_[slot] = BlurTime::Clock::now();
    streams_[slot].submit(in.data.data());
    errors_[slot] = cudaGetLastError();
    pushed_++;
  }

  void popOldest() {
    int slot = popped_ % STREAM_COUNT;
    popped_++;

    auto out = std::make_unique<Image>();
    out->header = headers_[slot];
    out->width = WIDTH;
    out->height = HEIGHT;
    out->encoding = "mono8";
    out->step = WIDTH;
    out->data.resize(WIDTH * HEIGHT);
    streams_[slot].wait(out->data.data());
    auto end = BlurTime::Clock::now();

    cudaError_t error = cudaGetLastError();
    if (errors_[slot] != cudaSuccess) {
      error = errors_[slot];
    }
    if (error != cudaSuccess) {
      RCLCPP_ERROR(get_logger(), "cuda: %s", cudaGetErrorString(error));
      return;
    }

    blurTime_.add(starts_[slot], end);
    pub_->publish(std::move(out));
  }

  FrameStream streams_[STREAM_COUNT];
  std_msgs::msg::Header headers_[STREAM_COUNT];
  cudaError_t errors_[STREAM_COUNT];
  BlurTime::Clock::time_point starts_[STREAM_COUNT];
  BlurTime blurTime_{get_logger()};
  BlurTime waitTime_{get_logger(), "wait"};
  BlurTime recvTime_{get_logger(), "recv"};
  int pushed_ = 0;
  int popped_ = 0;

  std::queue<Image::UniquePtr> subDataQueue;
  std::mutex subMutex;
  std::condition_variable subReady;
  bool finished_ = false;

  rclcpp::Subscription<Image>::SharedPtr sub_;
  rclcpp::Publisher<Image>::SharedPtr pub_;
  std::thread worker_;
};

#endif
