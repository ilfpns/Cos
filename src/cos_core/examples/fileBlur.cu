#include <chrono>
#include <fstream>
#include <iostream>
#include <cos_core/blurWorker.hpp>

int main() {
  BlurConfig config;
  config.width = 1920;
  config.height = 1080;
  config.queueLimit = 0;

  int n = config.width * config.height;
  std::vector<uint8_t> result;
  int doneCount = 0;
  auto onFrame = [&](uint64_t, std::vector<uint8_t> image) {
      result.insert(result.end(), image.begin(), image.end());
      doneCount++;
  };
  BlurWorker blur(config, onFrame);

  auto start = std::chrono::steady_clock::now();

  uint64_t id = 0;
  std::ifstream in("input.rgb", std::ios::binary);
  while (true) {
    std::vector<uint8_t> frame(n * 3);
    in.read((char*)frame.data(), frame.size());
    if (!in) {
      break;
    }

    blur.push(id++, std::move(frame));
  }
  blur.finish();

  auto end = std::chrono::steady_clock::now();
  std::chrono::duration<double, std::milli> elapsed = end - start;

  std::cout << "done: " << doneCount << std::endl;
  if (doneCount == 0) {
    std::cout << "input.rgb read failed" << std::endl;
    return 1;
  }
  std::cout << "total: " << elapsed.count() << " ms" << std::endl;
  std::cout << "per frame: " << elapsed.count() / doneCount << " ms" << std::endl;

  std::ofstream out("output.gray", std::ios::binary);
  out.write((char*)result.data(), result.size());
  if (!out) {
    std::cout << "output.gray write failed" << std::endl;
    return 1;
  }

  return 0;
}
