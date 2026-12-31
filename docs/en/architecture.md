<div align="right">
  <a href="../architecture.md"><img alt="한국어" src="https://img.shields.io/badge/%ED%95%9C%EA%B5%AD%EC%96%B4-30363D?style=flat-square"></a>
  <a href="architecture.md"><img alt="English" src="https://img.shields.io/badge/English-FF4F1F?style=flat-square"></a>
</div>

# Architecture

## ROS2 nodes

![COS ROS2 node architecture](../ros2_architecture.png)

The diagram is labeled in Korean. Its measurements, `blur.launch.py` and `intra.launch.py` refer to commit `31d3ffb`, before the library was split out. Everything now runs from `main.launch.py`, using the merged, single-process layout.

| Executable | Role |
|---|---|
| `camera` | Publishes frames read from a webcam or a file to `image_raw` |
| `cpuCompute` | Single-threaded CPU blur (baseline) |
| `gpuIntra` | Runs the `Camera` and `gpuWorker` nodes in one process. Receiving and processing use separate threads, with 3 streams. The queue holds up to 2 frames and drops the oldest when it falls behind |
| `measure` | Subscribes to `image_blur` and prints latency p50, p99, FPS and drops every 300 frames |

Both topics use `sensor_msgs/Image` with `KeepLast(2)`, `reliable` QoS.

## CUDA pipeline

[![COS blur pipeline architecture](../architecture.png)](../architecture.pdf)

This diagram, also in Korean, was drawn before ROS2 was added. The ROS2 topics it marks as planned are now connected, and the consumer thread is created by `BlurWorker`, not `main`.

Frame `i` goes to stream `i % 3`, and each stream processes it in this order.

```
frame → hostIn (pinned) → devIn → horizontal blur → devTemp → vertical blur → devOut → hostOut (pinned) → result
```

| Component | Role |
|---|---|
| `BlurWorker` | Queues frames and passes them to `BlurPipeline` on its own thread |
| `BlurPipeline` | Hands frames to 3 streams in turn and calls the callback for each finished frame |
| `FrameStream` | Owns one stream and its buffers. Allocates in the constructor and frees in the destructor (RAII) |
| `horizontalKernel` | Converts RGB to grayscale while averaging horizontally |
| `verticalKernel` | Averages vertically |

- **Pinned memory**: buffers are allocated with `cudaMallocHost` so `cudaMemcpyAsync` does not block the CPU.
- **Separable blur**: the 11×11 blur, which read 121 values per pixel, is split into 11 horizontal and 11 vertical reads.
- **Overlapping streams**: one stream copies while another computes. With the earlier non-separable blur, this cut processing time by about 50% compared with a single stream. It helps when frames arrive back to back, as from a file. In the [ROS2 measurements](performance.md), processing (about 3ms) is shorter than the camera period, so streams rarely overlap.

## Folders

```
src/
├─ cos_core/            CUDA library (no ROS dependency)
│  ├─ include/cos_core/ public headers; settings are BlurConfig in blurConfig.hpp
│  ├─ src/              BlurWorker, BlurPipeline, FrameStream, CUDA kernel
│  └─ examples/         fileBlur.cu: runs just the pipeline on a file
└─ cos_ros/             ROS2 package (named cos_blur)
   ├─ launch/           main.launch.py
   └─ src/              node implementations and mains
      └─ header/        node declarations
```
