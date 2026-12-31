
cmake_minimum_required(VERSION 3.20)

project(CUDA_ROS2 LANGUAGES CXX CUDA)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CUDA_STANDARD 20)
set(CMAKE_CUDA_STANDARD_REQUIRED ON)

if(NOT CMAKE_BUILD_TYPE)
    set(CMAKE_BUILD_TYPE Release)
endif()

find_package(CUDAToolkit REQUIRED)
find_package(Threads REQUIRED)

add_subdirectory(src/cos_core)

add_executable(CUDA_ROS2 src/cos_core/examples/fileBlur.cu)

target_link_libraries(CUDA_ROS2 PRIVATE cos_core)
