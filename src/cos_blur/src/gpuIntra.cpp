#include "header/camera.hpp"
#include "header/gpuWorker.hpp"

int main(int argc, char** argv) {
  rclcpp::init(argc, argv);
  {
    auto options = rclcpp::NodeOptions().use_intra_process_comms(true);
    auto camera = std::make_shared<Camera>(options);
    auto worker = std::make_shared<gpuWorker>(options);

    rclcpp::executors::MultiThreadedExecutor executor;
    executor.add_node(camera);
    executor.add_node(worker);
    executor.spin();
  }
  rclcpp::shutdown();
}
