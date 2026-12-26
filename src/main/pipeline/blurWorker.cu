#include "blurWorker.hpp"

BlurWorker::BlurWorker(std::function<void(int, const uint8_t*)> onFrame)
    : pipeline(onFrame), worker(&BlurWorker::run, this) {
}

BlurWorker::~BlurWorker() {
    finish();
}

void BlurWorker::push(std::vector<uint8_t> frame) {
    std::lock_guard<std::mutex> lock(queueMutex);
    // Avoid unnecessary copies (move)
    tasks.push(std::move(frame));
    taskReady.notify_one();
}

void BlurWorker::finish() {
    {
        std::lock_guard<std::mutex> lock(queueMutex);
        finished = true;
        taskReady.notify_one();
    }

    if (worker.joinable()) {
        worker.join();
    }
}

void BlurWorker::run() {
    while (true) {
        std::unique_lock<std::mutex> lock(queueMutex);
        if (tasks.empty()) {
            lock.unlock();
            pipeline.flush();
            lock.lock();
        }

        taskReady.wait(lock, [&]() {
            return !tasks.empty() || finished;
        });
        if (tasks.empty()) {
            break;
        }

        std::vector<uint8_t> frame = std::move(tasks.front());
        tasks.pop();
        lock.unlock();

        pipeline.push(frame.data());
    }
}
