#include <cuda_runtime.h>
#include "blurKernel.cuh"

__global__ void horizontalKernel(uint8_t* deviceInMem, float* deviceTempMem, int width, int height, int radius) {
  int i = blockIdx.x * blockDim.x + threadIdx.x;

  if (i < width * height) {
    int x = i % width;
    int y = i / width;
    float sum = 0.0f;
    int count = 0;

    for (int nx = x - radius; nx <= x + radius; nx++) {
      if (nx >= 0 && nx < width) {
        int p = (y * width + nx) * 3;
        sum += 0.299f * deviceInMem[p] + 0.587f * deviceInMem[p + 1] + 0.114f * deviceInMem[p + 2];
        count++;
      }
    }

    deviceTempMem[i] = sum / count;
  }
}

__global__ void verticalKernel(float* deviceTempMem, uint8_t* deviceOutMem, int width, int height, int radius) {
  int i = blockIdx.x * blockDim.x + threadIdx.x;

  if (i < width * height) {
    int x = i % width;
    int y = i / width;
    float sum = 0.0f;
    int count = 0;

    for (int ny = y - radius; ny <= y + radius; ny++) {
      if (ny >= 0 && ny < height) {
        sum += deviceTempMem[ny * width + x];
        count++;
      }
    }

    deviceOutMem[i] = (uint8_t)(sum / count);
  }
}
