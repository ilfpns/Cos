#include <cos_core/blurWorker.hpp>
#include <stdexcept>

BlurWorker::BlurWorker(const BlurConfig& config, OnFrame onFrame, KernelFn kernel)
    : pipeline(config, std::move(onFrame), std::move(kernel)),
      frameSize(config.width * config.height * 3),
      queueLimit(config.queueLimit),
      worker(&BlurWorker::run, this) {
}

BlurWorker::~BlurWorker() {
    stop();
}

void BlurWorker::push(uint64_t id, std::vector<uint8_t> frame) {
    if (frame.size() != frameSize) {
        throw std::invalid_argument("frame size does not match the config");
    }

    std::lock_guard<std::mutex> lock(queueMutex);
    if (error) {
        std::rethrow_exception(error);
    }

    if (queueLimit > 0 && tasks.size() == queueLimit) {
        tasks.pop();
    }
    tasks.push({id, std::move(frame)});
    taskReady.notify_one();
}

void BlurWorker::finish() {
    stop();
    if (error) {
        std::rethrow_exception(error);
    }
}

void BlurWorker::stop() {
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
    try {
        process();
    } catch (...) {
        std::lock_guard<std::mutex> lock(queueMutex);
        error = std::current_exception();
    }
}

void BlurWorker::process() {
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

        Task task = std::move(tasks.front());
        tasks.pop();
        lock.unlock();

        pipeline.push(task.id, task.frame.data());
    }
}
