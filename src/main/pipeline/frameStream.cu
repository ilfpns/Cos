#include "framestream.hpp"
#include <__clang_cuda_runtime_wrapper.h>

class FrameStream {
    public:
        FrameStream();
        ~FrameStream();
        FrameStream(const FrameStream&) = delete;
        FrameStream& operator=(const FrameStream&) = delete;

        void submit(const uint8_t* frame);
        void wait(uint8_t* result);
    private:
        cudaStream_t streams;
        uint8_t *hostIn, *hostOut;
        uint8_t *devIn, *devOut;
        float *devTemp;
};

FrameStream::FrameStream() {

}

FrameStream::~FrameStream() {

}

void FrameStream::submit(const uint8_t* frame) {

}

void FrameStream::wait(uint8_t* result) {

}
