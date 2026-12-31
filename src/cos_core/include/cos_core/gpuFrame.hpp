#ifndef GPUFRAME
#define GPUFRAME

#include <cstdint>
#include <functional>

struct CUstream_st;

struct GpuFrame {
    const uint8_t* in;
    uint8_t* out;
    float* temp;
    int width;
    int height;
    CUstream_st* stream;
};

using KernelFn = std::function<void(const GpuFrame&)>;

#endif
