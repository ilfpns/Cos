#include "main.hpp"
#include "pipeline/blurWorker.hpp"

int main() {
  int n = WIDTH * HEIGHT;
  std::vector<uint8_t> result;
  int doneCount = 0;
  auto onFrame = [&](int index, const uint8_t* image) {
      result.insert(result.end(), image, image + n);
      doneCount++;
  };
  BlurWorker blur(onFrame);

  auto start = std::chrono::steady_clock::now();

  std::ifstream in("input.rgb", std::ios::binary);
  while (true) {
    std::vector<uint8_t> frame(n * 3);
    in.read((char*)frame.data(), frame.size());
    if (!in) {
      break;
    }

    blur.push(std::move(frame));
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
