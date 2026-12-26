#ifndef BLURPIPELINE
#define BLURPIPELINE

#include <cstdint>
#include <functional>
#include <vector>
#include "../main.hpp"
#include "framestream.hpp"

class BlurPipeline {
    public:
        BlurPipeline(std::function<void(int, const uint8_t*)> onFrame);

        void push(const uint8_t* frame);
        void flush();

    private:
        void popOldest();

        FrameStream streams[STREAM_COUNT];
        std::function<void(int, const uint8_t*)> onFrame;
        std::vector<uint8_t> output;
        int pushed = 0;
        int popped = 0;
};

#endif
