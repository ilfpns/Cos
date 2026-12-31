cmake_minimum_required(VERSION 3.8)
project(cos_blur)

if(NOT CMAKE_BUILD_TYPE)
  set(CMAKE_BUILD_TYPE Release)
endif()

if(CMAKE_COMPILER_IS_GNUCXX OR CMAKE_CXX_COMPILER_ID MATCHES "Clang")
  add_compile_options("$<$<COMPILE_LANGUAGE:CXX>:-Wall;-Wextra;-Wpedantic>")
endif()

# find dependencies
find_package(ament_cmake REQUIRED)
find_package(cos_core REQUIRED)
find_package(rclcpp REQUIRED)
find_package(sensor_msgs REQUIRED)
find_package(OpenCV REQUIRED COMPONENTS core imgproc videoio)

add_executable(camera src/cameraMain.cpp src/camera.cpp src/exception.cpp)
ament_target_dependencies(camera rclcpp sensor_msgs OpenCV)

add_executable(cpuCompute src/cpuComputeMain.cpp src/cpuCompute.cpp src/exception.cpp)
ament_target_dependencies(cpuCompute rclcpp sensor_msgs)

add_executable(measure src/measureMain.cpp src/measure.cpp src/exception.cpp)
ament_target_dependencies(measure rclcpp sensor_msgs)

install(TARGETS camera cpuCompute measure DESTINATION lib/${PROJECT_NAME})
install(DIRECTORY launch DESTINATION share/${PROJECT_NAME})

if(COS_CORE_HAS_CUDA)
  add_executable(gpuIntra src/gpuIntra.cpp src/camera.cpp src/gpuWorker.cpp
    src/exception.cpp)
  ament_target_dependencies(gpuIntra rclcpp sensor_msgs OpenCV)
  target_link_libraries(gpuIntra cos::core)
  install(TARGETS gpuIntra DESTINATION lib/${PROJECT_NAME})
else()
  message(STATUS "cos_core built without CUDA, skipping gpuIntra")
endif()

if(BUILD_TESTING)
  find_package(ament_lint_auto REQUIRED)
  # the following line skips the linter which checks for copyrights
  # comment the line when a copyright and license is added to all source files
  set(ament_cmake_copyright_FOUND TRUE)
  # the following line skips cpplint (only works in a git repo)
  # comment the line when this package is in a git repo and when
  # a copyright and license is added to all source files
  set(ament_cmake_cpplint_FOUND TRUE)
  ament_lint_auto_find_test_dependencies()
endif()

ament_package()
