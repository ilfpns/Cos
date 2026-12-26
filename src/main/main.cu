#include "main.hpp"
#include "deviceFunc/stream.cuh"
#include "pipeline/framestream.hpp"

static void createStream(cudaStream_t* streams, int count) {
  for (int i = 0; i < count; i++) {
    cudaStreamCreate(&streams[i]);
  }
}

__host__ std::vector<uint8_t> hostCore(const std::vector<uint8_t>& frames) {
  cudaStream_t streams[STREAM_COUNT];

  int n = WIDTH * HEIGHT;
  int block = (n + THREAD - 1) / THREAD;

  uint8_t *hostIn[STREAM_COUNT], *hostOut[STREAM_COUNT];
  uint8_t *devIn[STREAM_COUNT], *devOut[STREAM_COUNT];
  float *devTemp[STREAM_COUNT];

  for (int i = 0; i < STREAM_COUNT; i++) {
    cudaMallocHost(&hostIn[i], n * 3);
    cudaMallocHost(&hostOut[i], n);
    cudaMalloc(&devIn[i], n * 3);
    cudaMalloc(&devOut[i], n);
    cudaMalloc(&devTemp[i], n * sizeof(float));
  }

  createStream(streams, STREAM_COUNT);
  std::vector<uint8_t> result(n * FRAME_COUNT);

  auto start = std::chrono::steady_clock::now();

  for (int i = 0; i < FRAME_COUNT; i++) {
    int k = i % STREAM_COUNT;

    if (i >= STREAM_COUNT) {
      cudaStreamSynchronize(streams[k]);
      std::memcpy(&result[(i - STREAM_COUNT) * n], hostOut[k], n);
    }

    std::memcpy(hostIn[k], &frames[i * n * 3], n * 3);

    cudaMemcpyAsync(devIn[k], hostIn[k], n * 3, cudaMemcpyHostToDevice, streams[k]);
    horizontalKernel <<<block, THREAD, 0, streams[k]>>> (devIn[k], devTemp[k], n);
    verticalKernel <<<block, THREAD, 0, streams[k]>>> (devTemp[k], devOut[k], n);
    cudaMemcpyAsync(hostOut[k], devOut[k], n, cudaMemcpyDeviceToHost, streams[k]);
  }

  for (int i = FRAME_COUNT - STREAM_COUNT; i < FRAME_COUNT; i++) {
    int k = i % STREAM_COUNT;
    cudaStreamSynchronize(streams[k]);
    std::memcpy(&result[i * n], hostOut[k], n);
  }

  auto end = std::chrono::steady_clock::now();
  std::chrono::duration<double, std::milli> elapsed = end - start;

  std::cout << "GPU total: " << elapsed.count() << " ms" << std::endl;
  std::cout << "GPU per frame: " << elapsed.count() / FRAME_COUNT << " ms" << std::endl;

  for (int i = 0; i < STREAM_COUNT; i++) {
    cudaStreamDestroy(streams[i]);
    cudaFreeHost(hostIn[i]);
    cudaFreeHost(hostOut[i]);
    cudaFree(devIn[i]);
    cudaFree(devOut[i]);
    cudaFree(devTemp[i]);
  }

  std::cout << "Main core func ended" << std::endl;
  return result;
}

int main() {
  std::vector<uint8_t> frames(WIDTH * HEIGHT * 3 * FRAME_COUNT);
  std::ifstream in("input.rgb", std::ios::binary);
  in.read((char*)frames.data(), frames.size());
  if (!in) {
    std::cout << "input.rgb read failed" << std::endl;
    return 1;
  }

  std::vector<uint8_t> result = hostCore(frames);

  std::ofstream out("output.gray", std::ios::binary);
  out.write((char*)result.data(), result.size());
  if (!out) {
    std::cout << "output.gray write failed" << std::endl;
    return 1;
  }

  return 0;
}
