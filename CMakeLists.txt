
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

# src 아래의 .cpp / .cu 를 전부 자동으로 포함
file(GLOB_RECURSE SOURCES CONFIGURE_DEPENDS src/main/*.cpp src/main/*.cu)

add_executable(CUDA_ROS2 ${SOURCES})

target_include_directories(CUDA_ROS2 PRIVATE
    src/main
)

target_link_libraries(CUDA_ROS2 PRIVATE CUDA::cudart Threads::Threads)
