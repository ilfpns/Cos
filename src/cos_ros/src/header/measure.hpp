#ifndef MEASURE
#define MEASURE

#include <vector>
#include "imageQos.hpp"

class measure : public rclcpp::Node {
 public:
  measure();

 private:
  using Image = sensor_msgs::msg::Image;

  void callback(const Image& in);

  std::vector<double> latency_;
  rclcpp::Time begin_;
  int last_ = -1;
  int drops_ = 0;
  rclcpp::Subscription<Image>::SharedPtr sub_;
};

#endif
