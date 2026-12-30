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
find_package(rclcpp REQUIRED)
find_package(sensor_msgs REQUIRED)

add_executable(camera src/camera.cpp)
ament_target_dependencies(camera rclcpp sensor_msgs)

add_executable(cpuCompute src/cpuCompute.cpp)
ament_target_dependencies(cpuCompute rclcpp sensor_msgs)

add_executable(measure src/measure.cpp)
ament_target_dependencies(measure rclcpp sensor_msgs)

install(TARGETS camera cpuCompute measure DESTINATION lib/${PROJECT_NAME})
install(DIRECTORY launch DESTINATION share/${PROJECT_NAME})

include(CheckLanguage)
check_language(CUDA)
if(CMAKE_CUDA_COMPILER)
  set(CMAKE_CUDA_STANDARD 20)
  set(CMAKE_CUDA_STANDARD_REQUIRED ON)
  enable_language(CUDA)
  find_package(CUDAToolkit REQUIRED)

  set(CMAKE_CUDA_RUNTIME_LIBRARY Shared)
  set(CUDA_DIR ${CMAKE_CURRENT_SOURCE_DIR}/../main)
  add_library(blurCore STATIC
    ${CUDA_DIR}/pipeline/frameStream.cu
    ${CUDA_DIR}/deviceFunc/stream.cu)
  target_include_directories(blurCore PUBLIC ${CUDA_DIR})
  target_link_libraries(blurCore CUDA::cudart)

  foreach(node gpuCompute gpuWorker gpuIntra)
    add_executable(${node} src/${node}.cpp)
    ament_target_dependencies(${node} rclcpp sensor_msgs)
    target_link_libraries(${node} blurCore)
  endforeach()
  install(TARGETS gpuCompute gpuWorker gpuIntra DESTINATION lib/${PROJECT_NAME})
else()
  message(STATUS "CUDA not found, skipping GPU nodes")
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
