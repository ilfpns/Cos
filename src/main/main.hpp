#ifndef MAINHPP
#define MAINHPP

#include <iostream>
#include <cuda_runtime.h>
#include <vector>
#include <cstdint>

// ROS2 Camera 모듈 대체 상수
#define WIDTH 1920
#define HEIGHT 1080
#define THREAD 256

__host__ void hostCore(const std::vector<uint8_t>& frame);

#endif
