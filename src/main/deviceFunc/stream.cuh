#ifndef STREAM
#define STREAM

#include <cstdint>

__global__ void imageFilterKernel(uint8_t* deviceInMem, uint8_t* deviceOutMem, int num);
__global__ void horizontalKernel(uint8_t* deviceInMem, float* deviceTempMem, int num);
__global__ void verticalKernel(float* deviceTempMem, uint8_t* deviceOutMem, int num);


#endif
