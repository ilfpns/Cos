#ifndef MAINHPP
#define MAINHPP

#include <cuda_device_runtime_api.h>
#include <cuda_runtime.h>
#include <cuda_runtime_api.h>
#include <chrono>
#include <vector>
#include <iostream>
#include <fstream>
#include <cstdint>
#include <cstring>

#include <thread>
#include <mutex>
#include <condition_variable>
#include <queue>

// ROS2 Camera 모듈 대체 상수
#define WIDTH 1920
#define HEIGHT 1080
#define THREAD 256
#define STREAM_COUNT 3
#define FRAME_COUNT 10
#define BLUR_RADIUS 5

#endif
