#ifndef BLURPIPELINE
#define BLURPIPELINE

#include <cstdint>
#include <functional>
#include <vector>
#include "../main.hpp"
#include "framestream.hpp"

class BlurPipeline {
    public:
        std::vector<uint8_t> process(const std::vector<uint8_t>& frames,
                                     std::function<void(int, const uint8_t*)> onFrame);

    private:
        FrameStream streams[STREAM_COUNT];
};

#endif
