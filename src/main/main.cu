#include "main.hpp"
#include "deviceFunc/stream.cuh"
#include <cuda_runtime.h>
#include <cuda_runtime_api.h>
#include <chrono>
#include <vector>

__host__ std::vector<uint8_t> hostCore(const std::vector<uint8_t>& frame) {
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

  auto start = std::chrono::steady_clock::now();
  cudaMemcpyAsync(devIn, hostIn, n * 3, cudaMemcpyHostToDevice, mainStream);
  firstKernel <<<block, THREAD, 0, mainStream>>> (devIn, devOut, n);

  cudaMemcpyAsync(hostOut,devOut, n * 3, cudaMemcpyDeviceToHost, mainStream);

  cudaStreamSynchronize(mainStream);
  auto end = std::chrono::steady_clock::now();
  std::chrono::duration<double, std::milli> elapsed = end - start;

  std::cout << "GPU: " << elapsed.count() << " ms" << std::endl;
  std::cout << "Result : " << (int)hostOut[0] << std::endl;

  std::vector<uint8_t> result(hostOut, hostOut + n);
  cudaStreamDestroy(mainStream);

  cudaFreeHost(hostIn);
  cudaFreeHost(hostOut);
  cudaFree(devIn);
  cudaFree(devOut);

  std::cout << "Main core func ended" << std::endl;
  return result;
}

int main() {
  std::vector<uint8_t> frame(WIDTH * HEIGHT * 3);
  std::ifstream in("input.rgb", std::ios::binary);
  in.read((char*)frame.data(), frame.size());
  if (!in) {
    std::cout << "input.rgb read failed" << std::endl;
    return 1;
  }

  std::vector<uint8_t> result = hostCore(frame);

  std::ofstream out("output.gray", std::ios::binary);
  out.write((char*)result.data(), result.size());
  if (!out) {
    std::cout << "output.gray write failed" << std::endl;
    return 1;
  }

  return 0;
}
