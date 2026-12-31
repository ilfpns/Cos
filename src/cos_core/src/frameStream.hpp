#ifndef FRAMESTREAM
#define FRAMESTREAM

#include <cstdint>
#include <cuda_runtime.h>
#include <cos_core/blurConfig.hpp>

class FrameStream {
    public:
        explicit FrameStream(const BlurConfig& config);
        ~FrameStream();
        FrameStream(const FrameStream&) = delete;
        FrameStream& operator=(const FrameStream&) = delete;

        void submit(const uint8_t* frame);
        void wait(uint8_t* result);
    private:
        void release();

        int width;
        int height;
        int radius;
        cudaStream_t streams = nullptr;
        uint8_t *hostIn = nullptr, *hostOut = nullptr;
        uint8_t *devIn = nullptr, *devOut = nullptr;
        float *devTemp = nullptr;
};

#endif
