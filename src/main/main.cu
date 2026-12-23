#include "main.hpp"
#include "deviceFunc/stream.cuh"

static void createStream(cudaStream_t* streams, int count) {
  for (int i = 0; i < count; i++) {
    cudaStreamCreate(&streams[i]);
  }
}

__host__ std::vector<uint8_t> hostCore(const std::vector<uint8_t>& frame) {
  cudaStream_t streams[STREAM_COUNT];

  int n = WIDTH * HEIGHT;
  int block = (n + THREAD - 1) / THREAD;

  uint8_t *hostIn[STREAM_COUNT], *hostOut[STREAM_COUNT];
  uint8_t *devIn[STREAM_COUNT], *devOut[STREAM_COUNT];

  for (int i = 0; i < STREAM_COUNT; i++) {
    cudaMallocHost(&hostIn[i], n * 3);
    cudaMallocHost(&hostOut[i], n);
    cudaMalloc(&devIn[i], n * 3);
    cudaMalloc(&devOut[i], n);

    cudaMemcpy(hostIn[i], frame.data(), n * 3, cudaMemcpyHostToHost);
  }

  createStream(streams, STREAM_COUNT);
  auto start = std::chrono::steady_clock::now();

  for (int i = 0; i < STREAM_COUNT; i++) {
    cudaMemcpyAsync(devIn[i], hostIn[i], n * 3, cudaMemcpyHostToDevice, streams[i]);
    firstKernel <<<block, THREAD, 0, streams[i]>>> (devIn[i], devOut[i], n);
    cudaMemcpyAsync(hostOut[i], devOut[i], n, cudaMemcpyDeviceToHost, streams[i]);
  }

  for (int i = 0; i < STREAM_COUNT; i++) {
    cudaStreamSynchronize(streams[i]);
  }

  auto end = std::chrono::steady_clock::now();
  std::chrono::duration<double, std::milli> elapsed = end - start;

  std::cout << "GPU: " << elapsed.count() << " ms" << std::endl;
  for (int i = 0; i < STREAM_COUNT; i++) {
    std::cout << "Result " << i << " : " << (int)hostOut[i][0] << std::endl;
  }

  std::vector<uint8_t> result(hostOut[0], hostOut[0] + n);

  for (int i = 0; i < STREAM_COUNT; i++) {
    cudaStreamDestroy(streams[i]);
    cudaFreeHost(hostIn[i]);
    cudaFreeHost(hostOut[i]);
    cudaFree(devIn[i]);
    cudaFree(devOut[i]);
  }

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
