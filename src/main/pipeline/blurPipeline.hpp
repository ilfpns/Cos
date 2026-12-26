#ifndef BLURPIPELINE
#define BLURPIPELINE

#include <cstdint>
#include <vector>
#include "../main.hpp"
#include "framestream.hpp"

class BlurPipeline {
    public:
        std::vector<uint8_t> process(const std::vector<uint8_t>& frames);

    private:
        FrameStream streams[STREAM_COUNT];
};

#endif
