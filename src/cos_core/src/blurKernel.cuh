#ifndef BLURKERNEL
#define BLURKERNEL

#include <cstdint>

__global__ void horizontalKernel(uint8_t* deviceInMem, float* deviceTempMem, int width, int height, int radius);
__global__ void verticalKernel(float* deviceTempMem, uint8_t* deviceOutMem, int width, int height, int radius);

#endif
