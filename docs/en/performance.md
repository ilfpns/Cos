<div align="right">
  <a href="../performance.md"><img alt="한국어" src="https://img.shields.io/badge/%ED%95%9C%EA%B5%AD%EC%96%B4-30363D?style=flat-square"></a>
  <a href="performance.md"><img alt="English" src="https://img.shields.io/badge/English-FF4F1F?style=flat-square"></a>
</div>

# Performance

`cpuCompute` and `gpuIntra` compared on a Jetson Orin Nano at 25W with clocks pinned, at 1920×1080. The CPU side is single-threaded.

| Camera period | End-to-end latency p50 | Processing time p50 | FPS | Dropped |
|---|---|---|---|---|
| 33ms | 154.8 → **4.7ms** | 101.2 → **3.1ms** | 9.6 → **30.3** | 68% → **0** |
| 16ms | 129.3 → **4.8ms** | 101.1 → **3.1ms** | 9.7 → **62.5** | 85% → **0** |
| 8ms | 117.6 → **4.6ms** | 100.9 → **2.9ms** | 9.6 → **125** | 92% → **0** |

- End-to-end latency runs from the camera's timestamp on the image until the result reaches the `measure` node.
- Processing time covers only the blur on the CPU, but also includes time spent waiting in the queue on the GPU.
- The CPU values were measured before the library was split out. The blur code has not changed since.
- With a 1920×1080 mp4 at a 33ms period, end-to-end latency p50 is also 4.7ms. Video decoding time is not included.

## The bottleneck was copying, not computing

When the camera period was cut to 8ms, blur time stayed the same but end-to-end latency rose sharply.

1. **Separate threads**: receiving images and submitting them to the GPU were moved to different threads. Latency fell to as low as 9ms, but reached 21ms on some runs, so it was not stable.
2. **Measuring each stage**: timing the path from camera to callback showed that the bottleneck was serializing and copying a 6.2MB image between processes.
3. **Merging into one process**: `use_intra_process_comms(true)` passes a pointer instead of the image.

| 8ms period | Before merging | After merging |
|---|---|---|
| Camera → callback p50 | 7.7–17.2ms | **0.1ms** |
| End-to-end latency p50 | 12.0–21.7ms | **3.9–4.0ms** |
| End-to-end latency p99 | 21.9–24.7ms | **4.0–7.2ms** |

Ranges over 6 alternating runs of each setup, 3600 frames per run. Both were measured at commit `31d3ffb`, before the library was split out.

## The cost of becoming a library

Turning the size and radius from constants into arguments raised end-to-end latency from 3.9ms to 4.5ms, measured over 4 alternating runs of each version. The kernels alone went from 0.87ms to 1.45ms, so nearly all of the increase comes from them: the compiler can no longer apply the optimizations it made for constant values. Throughput is still 125 FPS with 0 dropped frames.
