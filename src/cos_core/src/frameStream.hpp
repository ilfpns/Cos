#ifndef FRAMESTREAM
#define FRAMESTREAM

#include <cstdint>
#include <cuda_runtime.h>
#include <cos_core/blurConfig.hpp>
#include <cos_core/gpuFrame.hpp>

class FrameStream {
    public:
        FrameStream(const BlurConfig& config, KernelFn kernel);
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
        KernelFn kernel;
        cudaStream_t streams = nullptr;
        uint8_t *hostIn = nullptr, *hostOut = nullptr;
        uint8_t *devIn = nullptr, *devOut = nullptr;
        float *devTemp = nullptr;
};

#endif
