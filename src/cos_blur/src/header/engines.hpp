#ifndef ENGINES
#define ENGINES

#include <functional>
#include <vector>
#include "blurTime.hpp"
#include "imageQos.hpp"

constexpr int WIDTH = 1920;
constexpr int HEIGHT = 1080;
constexpr int BLUR_RADIUS = 5;

class cpu : public rclcpp::Node {
 public:
  cpu() : Node("cpuCompute"), temp_(WIDTH * HEIGHT) {
    pub_ = create_publisher<Image>("image_blur", imageQos());
    sub_ = create_subscription<Image>(
        "image_raw", imageQos(),
        std::bind(&cpu::callback, this, std::placeholders::_1));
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

    auto start = BlurTime::Clock::now();
    horizontal(in.data.data(), temp_.data());
    vertical(temp_.data(), out->data.data());
    blurTime_.add(start, BlurTime::Clock::now());

    pub_->publish(std::move(out));

    count_++;
    RCLCPP_INFO_THROTTLE(get_logger(), *get_clock(), 1000,
                         "%d frames, latency %.1f ms", count_,
                         (now() - in.header.stamp).seconds() * 1000);
  }

  void horizontal(const uint8_t* in, float* temp) {
    for (int y = 0; y < HEIGHT; y++) {
      for (int x = 0; x < WIDTH; x++) {
        float sum = 0.0f;
        int count = 0;

        for (int nx = x - BLUR_RADIUS; nx <= x + BLUR_RADIUS; nx++) {
          if (nx >= 0 && nx < WIDTH) {
            int p = (y * WIDTH + nx) * 3;
            sum += 0.299f * in[p] + 0.587f * in[p + 1] + 0.114f * in[p + 2];
            count++;
          }
        }

        temp[y * WIDTH + x] = sum / count;
      }
    }
  }

  void vertical(const float* temp, uint8_t* out) {
    for (int y = 0; y < HEIGHT; y++) {
      for (int x = 0; x < WIDTH; x++) {
        float sum = 0.0f;
        int count = 0;

        for (int ny = y - BLUR_RADIUS; ny <= y + BLUR_RADIUS; ny++) {
          if (ny >= 0 && ny < HEIGHT) {
            sum += temp[ny * WIDTH + x];
            count++;
          }
        }

        out[y * WIDTH + x] = (uint8_t)(sum / count);
      }
    }
  }

  std::vector<float> temp_;
  int count_ = 0;
  BlurTime blurTime_{get_logger()};
  rclcpp::Subscription<Image>::SharedPtr sub_;
  rclcpp::Publisher<Image>::SharedPtr pub_;
};

#endif
