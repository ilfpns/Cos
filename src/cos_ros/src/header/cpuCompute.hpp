#ifndef CPUCOMPUTE
#define CPUCOMPUTE

#include <vector>
#include "blurTime.hpp"
#include "imageQos.hpp"

constexpr int WIDTH = 1920;
constexpr int HEIGHT = 1080;
constexpr int BLUR_RADIUS = 5;

class cpu : public rclcpp::Node {
 public:
  cpu();

 private:
  using Image = sensor_msgs::msg::Image;

  void callback(const Image& in);
  void horizontal(const uint8_t* in, float* temp);
  void vertical(const float* temp, uint8_t* out);

  std::vector<float> temp_;
  int count_ = 0;
  BlurTime blurTime_{get_logger()};
  rclcpp::Subscription<Image>::SharedPtr sub_;
  rclcpp::Publisher<Image>::SharedPtr pub_;
};

#endif
