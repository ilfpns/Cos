#ifndef BLURWORKER
#define BLURWORKER

#include <condition_variable>
#include <cstdint>
#include <exception>
#include <mutex>
#include <queue>
#include <thread>
#include <vector>
#include "blurPipeline.hpp"

class BlurWorker {
    public:
        BlurWorker(const BlurConfig& config, OnFrame onFrame, KernelFn kernel = nullptr);
        ~BlurWorker();
        BlurWorker(const BlurWorker&) = delete;
        BlurWorker& operator=(const BlurWorker&) = delete;

        void push(uint64_t id, std::vector<uint8_t> frame);
        void finish();

    private:
        struct Task {
            uint64_t id;
            std::vector<uint8_t> frame;
        };

        void run();
        void process();
        void stop();

        BlurPipeline pipeline;
        size_t frameSize;
        size_t queueLimit;
        std::queue<Task> tasks;
        std::mutex queueMutex;
        std::condition_variable taskReady;
        bool finished = false;
        std::exception_ptr error;
        std::thread worker;
};

#endif
