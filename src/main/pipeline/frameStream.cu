#include "framestream.hpp"
#include "../main.hpp"
#include "../deviceFunc/stream.cuh"

FrameStream::FrameStream() {
    int n = WIDTH * HEIGHT;

    cudaMallocHost(&hostIn, n * 3);
    cudaMallocHost(&hostOut, n);
    cudaMalloc(&devIn, n * 3);
    cudaMalloc(&devOut, n);
    cudaMalloc(&devTemp, n * sizeof(float));
    cudaStreamCreate(&streams);
}

FrameStream::~FrameStream() {
    cudaStreamSynchronize(streams);
    cudaStreamDestroy(streams);
    cudaFreeHost(hostIn);
    cudaFreeHost(hostOut);
    cudaFree(devIn);
    cudaFree(devOut);
    cudaFree(devTemp);
}

void FrameStream::submit(const uint8_t* frame) {
    int n = WIDTH * HEIGHT;
    int block = (n + THREAD - 1) / THREAD;

    std::memcpy(hostIn, frame, n * 3);

    cudaMemcpyAsync(devIn, hostIn, n * 3, cudaMemcpyHostToDevice, streams);
    horizontalKernel <<<block, THREAD, 0, streams>>> (devIn, devTemp, n);
    verticalKernel <<<block, THREAD, 0, streams>>> (devTemp, devOut, n);
    cudaMemcpyAsync(hostOut, devOut, n, cudaMemcpyDeviceToHost, streams);
}

void FrameStream::wait(uint8_t* result) {
    int n = WIDTH * HEIGHT;

    cudaStreamSynchronize(streams);
    std::memcpy(result, hostOut, n);

}
