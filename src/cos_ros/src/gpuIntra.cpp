#include "header/camera.hpp"
#include "header/exception.hpp"
#include "header/gpuWorker.hpp"

int main(int argc, char** argv) {
  return runNode(argc, argv, []() {
    auto options = rclcpp::NodeOptions().use_intra_process_comms(true);
    auto worker = std::make_shared<gpuWorker>(options);
    std::shared_ptr<Camera> camera;

    rclcpp::executors::MultiThreadedExecutor executor;
    executor.add_node(worker);
    if (worker->declare_parameter<bool>("use_camera", true)) {
      camera = std::make_shared<Camera>(options);
      executor.add_node(camera);
    }
    executor.spin();
  });
}
