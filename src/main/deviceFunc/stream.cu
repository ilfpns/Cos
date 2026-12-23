#include "../main.hpp"
#include "stream.cuh"

__global__ void imageFilterKernel(uint8_t* deviceInMem, uint8_t* deviceOutMem, int num) {
  int i = blockIdx.x * blockDim.x + threadIdx.x;

  if (i < num) {
    int x = i % WIDTH;
    int y = i / WIDTH;
    float sum = 0.0f;
    int count = 0;

    for (int ny = y - BLUR_RADIUS; ny <= y + BLUR_RADIUS; ny++) {
      for (int nx = x - BLUR_RADIUS; nx <= x + BLUR_RADIUS; nx++) {
        if (nx >= 0 && nx < WIDTH && ny >= 0 && ny < HEIGHT) {
          int p = (ny * WIDTH + nx) * 3;
          sum += 0.299f * deviceInMem[p] + 0.587f * deviceInMem[p + 1] + 0.114f * deviceInMem[p + 2];
          count++;
        }
      }
    }

    deviceOutMem[i] = (uint8_t)(sum / count);
  }
}
