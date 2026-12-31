#ifndef CAMERA
#define CAMERA

#include <opencv2/core.hpp>
#include <opencv2/videoio.hpp>
#include "imageQos.hpp"

class Camera : public rclcpp::Node {
 public:
  explicit Camera(const rclcpp::NodeOptions& options = rclcpp::NodeOptions());

 private:
  using Image = sensor_msgs::msg::Image;

  bool open();
  void onTimer();
  bool readFrame(Image& msg);
  bool readRaw(Image& msg);
  bool readVideo(Image& msg);

  std::string path_;
  int width_;
  int height_;
  bool raw_;
  int count_ = 0;
  std::ifstream file_;
  cv::VideoCapture video_;
  cv::Mat frame_;
  rclcpp::Publisher<Image>::SharedPtr pub_;
  rclcpp::TimerBase::SharedPtr timer_;
};

#endif
