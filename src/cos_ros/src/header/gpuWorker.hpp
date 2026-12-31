#ifndef GPUWORKER
#define GPUWORKER

#include <map>
#include <memory>
#include <mutex>
#include <vector>
#include <cos_core/blurWorker.hpp>
#include "blurTime.hpp"
#include "imageQos.hpp"

class gpuWorker : public rclcpp::Node {
 public:
  explicit gpuWorker(
      const rclcpp::NodeOptions& options = rclcpp::NodeOptions());

 private:
  using Image = sensor_msgs::msg::Image;

  struct Pending {
    std_msgs::msg::Header header;
    BlurTime::Clock::time_point start;
  };

  void callback(Image::UniquePtr in);
  void publishResult(uint64_t id, std::vector<uint8_t> image);

  BlurConfig config_;
  BlurTime recvTime_{get_logger(), "recv"};
  BlurTime workTime_{get_logger(), "queue+blur"};
  uint64_t nextId_ = 0;
  std::map<uint64_t, Pending> pending_;
  std::mutex pendingMutex_;

  rclcpp::Subscription<Image>::SharedPtr sub_;
  rclcpp::Publisher<Image>::SharedPtr pub_;
  std::unique_ptr<BlurWorker> worker_;
};

#endif
