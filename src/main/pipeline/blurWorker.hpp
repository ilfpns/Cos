#ifndef BLURWORKER
#define BLURWORKER

#include <condition_variable>
#include <cstdint>
#include <functional>
#include <mutex>
#include <queue>
#include <thread>
#include <vector>
#include "blurPipeline.hpp"

class BlurWorker {
    public:
        BlurWorker(std::function<void(int, const uint8_t*)> onFrame);
        ~BlurWorker();
        BlurWorker(const BlurWorker&) = delete;
        BlurWorker& operator=(const BlurWorker&) = delete;

        void push(std::vector<uint8_t> frame);
        void finish();

    private:
        void run();

        BlurPipeline pipeline;
        std::queue<std::vector<uint8_t>> tasks;
        std::mutex queueMutex;
        std::condition_variable taskReady;
        bool finished = false;
        std::thread worker;
};

#endif
