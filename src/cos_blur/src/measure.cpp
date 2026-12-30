#include <algorithm>
#include <functional>
#include <vector>
#include "header/imageQos.hpp"

class measure : public rclcpp::Node {
	public:
		measure() : Node("measureNode") {
		sub_ = create_subscription<Image>("image_blur", imageQos(),
				std::bind(&measure::callback, this, std::placeholders::_1));	
		}
	
	private:
		using Image = sensor_msgs::msg::Image;

		void callback(const Image& in) {
			double ms = (now() - in.header.stamp).seconds() * 1000;
			latency_.push_back(ms);
			if (latency_.size() < 300) {
				return;
			}

			std::sort(latency_.begin(), latency_.end());
			RCLCPP_INFO(get_logger(), "p50 %.1f  p99 %.1f  max %.1f ms",
					latency_[150], latency_[297], latency_.back());
			latency_.clear();
		}
	
		std::vector<double> latency_;
		rclcpp::Subscription<Image>::SharedPtr sub_;
};

int main(int argc, char** argv) {
  rclcpp::init(argc, argv);
  rclcpp::spin(std::make_shared<measure>());
  rclcpp::shutdown();
}
