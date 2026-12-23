#include "stream.cuh"

__global__ void firstKernel(uint8_t* deviceInMem, uint8_t* deviceOutMem, int num) {
  int i = blockIdx.x * blockDim.x + threadIdx.x;

  if (i < num) {
    uint8_t r = deviceInMem[i * 3];
    uint8_t g = deviceInMem[i * 3 + 1];
    uint8_t b = deviceInMem[i * 3 + 2];

    deviceOutMem[i] = (uint8_t)(0.299f * r + 0.587f * g + 0.114f * b);
  }
}
