#ifndef BLURPIPELINE
#define BLURPIPELINE

#include <cstdint>
#include <functional>
#include <memory>
#include <vector>
#include "blurConfig.hpp"
#include "gpuFrame.hpp"

class FrameStream;

using OnFrame = std::function<void(uint64_t, std::vector<uint8_t>)>;

class BlurPipeline {
    public:
        BlurPipeline(const BlurConfig& config, OnFrame onFrame, KernelFn kernel = nullptr);
        ~BlurPipeline();

        void push(uint64_t id, const uint8_t* frame);
        void flush();

    private:
        void popOldest();

        BlurConfig config;
        std::vector<std::unique_ptr<FrameStream>> streams;
        std::vector<uint64_t> ids;
        OnFrame onFrame;
        int pushed = 0;
        int popped = 0;
};

#endif
