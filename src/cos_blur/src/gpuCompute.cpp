#include <functional>
#include <stdexcept>
#include "header/blurTime.hpp"
#include "header/imageQos.hpp"
#include "main.hpp"
#include "pipeline/framestream.hpp"

class gpu : public rclcpp::Node {
 public:
  gpu() : Node("gpuCompute") {
    cudaError_t error = cudaGetLastError();
    if (error != cudaSuccess) {
      throw std::runtime_error(cudaGetErrorString(error));
    }

    pub_ = create_publisher<Image>("image_blur", imageQos());
    sub_ = create_subscription<Image>(
        "image_raw", imageQos(),
        std::bind(&gpu::callback, this, std::placeholders::_1));
  }

 private:
  using Image = sensor_msgs::msg::Image;

  void callback(const Image& in) {
    if (in.width != WIDTH || in.height != HEIGHT || in.encoding != "rgb8" ||
        in.step != WIDTH * 3) {
      RCLCPP_WARN(get_logger(), "unsupported image: %ux%u %s", in.width,
                  in.height, in.encoding.c_str());
      return;
    }

    auto out = std::make_unique<Image>();
    out->header = in.header;
    out->width = WIDTH;
    out->height = HEIGHT;
    out->encoding = "mono8";
    out->step = WIDTH;
    out->data.resize(WIDTH * HEIGHT);

    waitTime_.add((now() - in.header.stamp).seconds() * 1000);
    auto start = BlurTime::Clock::now();
    stream_.submit(in.data.data());
    stream_.wait(out->data.data());
    auto end = BlurTime::Clock::now();

    cudaError_t error = cudaGetLastError();
    if (error != cudaSuccess) {
      RCLCPP_ERROR(get_logger(), "cuda: %s", cudaGetErrorString(error));
      return;
    }

    blurTime_.add(start, end);
    pub_->publish(std::move(out));
  }

  FrameStream stream_;
  BlurTime blurTime_{get_logger()};
  BlurTime waitTime_{get_logger(), "wait"};
  rclcpp::Subscription<Image>::SharedPtr sub_;
  rclcpp::Publisher<Image>::SharedPtr pub_;
};

int main(int argc, char** argv) {
  rclcpp::init(argc, argv);
  rclcpp::spin(std::make_shared<gpu>());
  rclcpp::shutdown();
}
