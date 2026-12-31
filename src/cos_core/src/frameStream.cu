#include "frameStream.hpp"
#include <cstring>
#include <utility>
#include "blurKernel.cuh"
#include "cudaCheck.hpp"

constexpr int THREAD = 256;

FrameStream::FrameStream(const BlurConfig& config, KernelFn kernel)
    : width(config.width), height(config.height), radius(config.radius), kernel(std::move(kernel)) {
    int n = width * height;

    try {
        cudaCheck(cudaMallocHost(&hostIn, n * 3));
        cudaCheck(cudaMallocHost(&hostOut, n));
        cudaCheck(cudaMalloc(&devIn, n * 3));
        cudaCheck(cudaMalloc(&devOut, n));
        cudaCheck(cudaMalloc(&devTemp, n * sizeof(float)));
        cudaCheck(cudaStreamCreate(&streams));
    } catch (...) {
        release();
        throw;
    }
}

FrameStream::~FrameStream() {
    release();
}

void FrameStream::release() {
    if (streams != nullptr) {
        cudaStreamSynchronize(streams);
        cudaStreamDestroy(streams);
    }
    cudaFreeHost(hostIn);
    cudaFreeHost(hostOut);
    cudaFree(devIn);
    cudaFree(devOut);
    cudaFree(devTemp);
}

void FrameStream::submit(const uint8_t* frame) {
    int n = width * height;
    int block = (n + THREAD - 1) / THREAD;

    std::memcpy(hostIn, frame, n * 3);

    cudaCheck(cudaMemcpyAsync(devIn, hostIn, n * 3, cudaMemcpyHostToDevice, streams));
    if (kernel) {
        GpuFrame gpuFrame{devIn, devOut, devTemp, width, height, streams};
        kernel(gpuFrame);
    } else {
        horizontalKernel <<<block, THREAD, 0, streams>>> (devIn, devTemp, width, height, radius);
        verticalKernel <<<block, THREAD, 0, streams>>> (devTemp, devOut, width, height, radius);
    }
    cudaCheck(cudaGetLastError());
    cudaCheck(cudaMemcpyAsync(hostOut, devOut, n, cudaMemcpyDeviceToHost, streams));
}

void FrameStream::wait(uint8_t* result) {
    int n = width * height;

    cudaCheck(cudaStreamSynchronize(streams));
    std::memcpy(result, hostOut, n);
}
