#include "main.hpp"
#include "deviceFunc/stream.cuh"
#include "pipeline/framestream.hpp"

__host__ std::vector<uint8_t> hostCore(const std::vector<uint8_t>& frames) {
  FrameStream streams[STREAM_COUNT];

  int n = WIDTH * HEIGHT;
  std::vector<uint8_t> result(n * FRAME_COUNT);

  auto start = std::chrono::steady_clock::now();

  for (int i = 0; i < FRAME_COUNT; i++) {
    int k = i % STREAM_COUNT;

    if (i >= STREAM_COUNT) {
      streams[k].wait(&result[(i - STREAM_COUNT) * n]);
    }

    streams[k].submit(&frames[i * n * 3]);
  }

  for (int i = FRAME_COUNT - STREAM_COUNT; i < FRAME_COUNT; i++) {
    streams[i % STREAM_COUNT].wait(&result[i * n]);
  }

  auto end = std::chrono::steady_clock::now();
  std::chrono::duration<double, std::milli> elapsed = end - start;

  std::cout << "GPU total: " << elapsed.count() << " ms" << std::endl;
  std::cout << "GPU per frame: " << elapsed.count() / FRAME_COUNT << " ms" << std::endl;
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
