#include "main.hpp"
#include "pipeline/blurPipeline.hpp"
#include <memory>
#include <mutex>
#include <queue>

int main() {
  std::vector<uint8_t> frames(WIDTH * HEIGHT * 3 * FRAME_COUNT);
  std::queue<std::vector<uint8_t>> mainTaskQueue;
  std::mutex queueMutex;
  std::condition_variable consumerThread;
  bool finished = false;

  std::thread t([&]() {
      std::ifstream in("input.rgb", std::ios::binary);
      in.read((char*)frames.data(), frames.size());

      std::lock_guard<std::mutex> lock(queueMutex);
      if (in) {
        // Avoid unnecessary copies (move)
        mainTaskQueue.push(std::move(frames));
      } else {
        finished = true;
      }
      consumerThread.notify_one();
  });

  auto pipeline = std::make_unique<BlurPipeline>();

  int doneCount = 0;
  auto onFrame = [&doneCount](int index, const uint8_t* image) {
      doneCount++;
  };

  std::unique_lock<std::mutex> lock(queueMutex);
  consumerThread.wait(lock, [&]() {
      return !mainTaskQueue.empty() || finished;
  });

  if (mainTaskQueue.empty()) {
    lock.unlock();
    t.join();
    std::cout << "input.rgb read failed" << std::endl;
    return 1;
  }

  std::vector<uint8_t> input = std::move(mainTaskQueue.front());
  mainTaskQueue.pop();
  lock.unlock();

  std::vector<uint8_t> result = pipeline->process(input, onFrame);
  t.join();
  std::cout << "done: " << doneCount << std::endl;

  std::ofstream out("output.gray", std::ios::binary);
  out.write((char*)result.data(), result.size());
  if (!out) {
    std::cout << "output.gray write failed" << std::endl;
    return 1;
  }

  return 0;
}
