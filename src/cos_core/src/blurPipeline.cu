#include <cos_core/blurPipeline.hpp>
#include <algorithm>
#include <climits>
#include <stdexcept>
#include "frameStream.hpp"

static void validate(const BlurConfig& config) {
    if (config.width < 1 || config.height < 1) {
        throw std::invalid_argument("width and height must be at least 1");
    }
    if (config.width > INT_MAX / 3 / config.height) {
        throw std::invalid_argument("image is too large");
    }
    if (config.radius < 0 || config.radius > std::max(config.width, config.height)) {
        throw std::invalid_argument("radius must be between 0 and the image size");
    }
    if (config.streamCount < 1) {
        throw std::invalid_argument("streamCount must be at least 1");
    }
    if (config.queueLimit < 0) {
        throw std::invalid_argument("queueLimit must be at least 0");
    }
}

BlurPipeline::BlurPipeline(const BlurConfig& config, OnFrame onFrame, KernelFn kernel)
    : config(config), onFrame(std::move(onFrame)) {
    validate(config);
    for (int i = 0; i < config.streamCount; i++) {
        streams.push_back(std::make_unique<FrameStream>(config, kernel));
    }
    ids.resize(config.streamCount);
}

BlurPipeline::~BlurPipeline() = default;

void BlurPipeline::push(uint64_t id, const uint8_t* frame) {
    if (pushed - popped == config.streamCount) {
        popOldest();
    }

    int slot = pushed % config.streamCount;
    ids[slot] = id;
    streams[slot]->submit(frame);
    pushed++;
}

void BlurPipeline::flush() {
    while (popped < pushed) {
        popOldest();
    }
}

void BlurPipeline::popOldest() {
    int slot = popped % config.streamCount;
    std::vector<uint8_t> output(config.width * config.height);
    streams[slot]->wait(output.data());
    popped++;
    onFrame(ids[slot], std::move(output));
}
