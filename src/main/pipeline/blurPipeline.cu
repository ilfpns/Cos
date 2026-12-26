#include "blurPipeline.hpp"

std::vector<uint8_t> BlurPipeline::process(const std::vector<uint8_t>& frames, std::function<void(int, const uint8_t*)> onFrame) {
    int n = WIDTH * HEIGHT;
    std::vector<uint8_t> result(n * FRAME_COUNT);

    auto start = std::chrono::steady_clock::now();

    for (int i = 0; i < FRAME_COUNT; i++) {
        int k = i % STREAM_COUNT;

        if (i >= STREAM_COUNT) {
            streams[k].wait(&result[(i - STREAM_COUNT) * n]);
            onFrame(i - STREAM_COUNT, &result[(i - STREAM_COUNT) * n]);
        }

        streams[k].submit(&frames[i * n * 3]);
    }

    for (int i = FRAME_COUNT - STREAM_COUNT; i < FRAME_COUNT; i++) {
        streams[i % STREAM_COUNT].wait(&result[i * n]);
        onFrame(i, &result[i * n]);
    }

    auto end = std::chrono::steady_clock::now();
    std::chrono::duration<double, std::milli> elapsed = end - start;

    std::cout << "GPU total: " << elapsed.count() << " ms" << std::endl;
    std::cout << "GPU per frame: " << elapsed.count() / FRAME_COUNT << " ms" << std::endl;
    std::cout << "Main core func ended" << std::endl;
    return result;
}
