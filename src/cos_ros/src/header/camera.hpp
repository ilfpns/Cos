#ifndef CAMERA
#define CAMERA

#include <vector>
#include "imageQos.hpp"

class Camera : public rclcpp::Node {
 public:
  explicit Camera(const rclcpp::NodeOptions& options = rclcpp::NodeOptions());

 private:
  using Image = sensor_msgs::msg::Image;

  void onTimer();
  bool readFrame(std::vector<uint8_t>& data);

  int count_ = 0;
  std::ifstream file_;
  rclcpp::Publisher<Image>::SharedPtr pub_;
  rclcpp::TimerBase::SharedPtr timer_;
};

#endif
