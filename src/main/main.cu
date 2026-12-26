#include "main.hpp"
#include "pipeline/blurPipeline.hpp"
#include <memory>
#include <mutex>
#include <queue>

int main() {
  int n = WIDTH * HEIGHT;
  std::queue<std::vector<uint8_t>> mainTaskQueue;
  std::mutex queueMutex;
  std::condition_variable consumerThread;
  bool finished = false;

  std::vector<uint8_t> result;
  int doneCount = 0;
  auto onFrame = [&](int index, const uint8_t* image) {
      result.insert(result.end(), image, image + n);
      doneCount++;
  };
  auto pipeline = std::make_unique<BlurPipeline>(onFrame);

  auto start = std::chrono::steady_clock::now();

  std::thread t([&]() {
      std::ifstream in("input.rgb", std::ios::binary);

      while (true) {
        std::vector<uint8_t> frame(n * 3);
        in.read((char*)frame.data(), frame.size());
        if (!in) {
          break;
        }

        std::lock_guard<std::mutex> lock(queueMutex);
        // Avoid unnecessary copies (move)
        mainTaskQueue.push(std::move(frame));
        consumerThread.notify_one();
      }

      std::lock_guard<std::mutex> lock(queueMutex);
      finished = true;
      consumerThread.notify_one();
  });

  while (true) {
    std::unique_lock<std::mutex> lock(queueMutex);
    if (mainTaskQueue.empty()) {
      lock.unlock();
      pipeline->flush();
      lock.lock();
    }

    consumerThread.wait(lock, [&]() {
        return !mainTaskQueue.empty() || finished;
    });
    if (mainTaskQueue.empty()) {
      break;
    }

    std::vector<uint8_t> frame = std::move(mainTaskQueue.front());
    mainTaskQueue.pop();
    lock.unlock();

    pipeline->push(frame.data());
  }
  t.join();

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
