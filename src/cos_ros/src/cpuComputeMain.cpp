#include "header/cpuCompute.hpp"
#include "header/exception.hpp"

int main(int argc, char** argv) {
  return runNode(argc, argv, []() {
    rclcpp::spin(std::make_shared<cpu>());
  });
}
