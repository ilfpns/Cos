#include "main.hpp"
#include "pipeline/blurPipeline.hpp"
#include <memory>

int main() {
  std::vector<uint8_t> frames(WIDTH * HEIGHT * 3 * FRAME_COUNT);
  std::ifstream in("input.rgb", std::ios::binary);
  in.read((char*)frames.data(), frames.size());
  if (!in) {
    std::cout << "input.rgb read failed" << std::endl;
    return 1;
  }

  auto pipeline = std::make_unique<BlurPipeline>();

  int doneCount = 0;
  auto onFrame = [&doneCount](int index, const uint8_t* image) { doneCount++; };

  std::vector<uint8_t> result = pipeline->process(frames, onFrame);
  std::cout << "done: " << doneCount << std::endl;

  std::ofstream out("output.gray", std::ios::binary);
  out.write((char*)result.data(), result.size());
  if (!out) {
    std::cout << "output.gray write failed" << std::endl;
    return 1;
  }

  return 0;
}
