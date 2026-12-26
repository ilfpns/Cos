#include "blurPipeline.hpp"

BlurPipeline::BlurPipeline(std::function<void(int, const uint8_t*)> onFrame)
    : onFrame(onFrame), output(WIDTH * HEIGHT) {
}

void BlurPipeline::push(const uint8_t* frame) {
    if (pushed - popped == STREAM_COUNT) {
        popOldest();
    }

    streams[pushed % STREAM_COUNT].submit(frame);
    pushed++;
}

void BlurPipeline::flush() {
    while (popped < pushed) {
        popOldest();
    }
}

void BlurPipeline::popOldest() {
    streams[popped % STREAM_COUNT].wait(output.data());
    onFrame(popped, output.data());
    popped++;
}
