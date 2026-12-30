#include "header/gpuWorker.hpp"

int main(int argc, char** argv) {
  rclcpp::init(argc, argv);
  rclcpp::spin(std::make_shared<gpuWorker>());
  rclcpp::shutdown();
}
