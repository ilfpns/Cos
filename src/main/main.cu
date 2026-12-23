#include "main.hpp"
#include "deviceFunc/stream.cuh"
#include <cuda_runtime.h>
#include <cuda_runtime_api.h>
#include <vector>

__host__ void hostCore(const std::vector<uint8_t>& frame) {
  cudaStream_t mainStream;

  int n = WIDTH * HEIGHT;
  int block = (n + THREAD - 1) / THREAD;

  uint8_t *hostIn, *hostOut, *devIn, *devOut;
  cudaMallocHost(&hostIn, n * 3);
  cudaMallocHost(&hostOut, n * 3);

  cudaMalloc(&devIn, n * 3);
  cudaMalloc(&devOut, n * 3);

  cudaMemcpy(hostIn, frame.data(), n * 3, cudaMemcpyHostToHost);

  cudaStreamCreate(&mainStream);
  cudaMemcpyAsync(devIn, hostIn, n * 3, cudaMemcpyHostToDevice, mainStream);
  firstKernel <<<block, THREAD, 0, mainStream>>> (devIn, devOut, n);

  cudaMemcpyAsync(hostOut,devOut, n * 3, cudaMemcpyDeviceToHost, mainStream);

  cudaStreamSynchronize(mainStream);
  std::cout << "Result : " << (int)hostOut[0] << std::endl;

  cudaStreamDestroy(mainStream);

  cudaFreeHost(hostIn);
  cudaFreeHost(hostOut);
  cudaFree(devIn);
  cudaFree(devOut);

  std::cout << "Main core func ended" << std::endl;
}

int main() {
    std::vector<uint8_t> frame(WIDTH * HEIGHT * 3, 128);
    hostCore(frame);

  return 0;
}
