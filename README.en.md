<div align="right">
  <a href="README.md"><img alt="한국어" src="https://img.shields.io/badge/%ED%95%9C%EA%B5%AD%EC%96%B4-30363D?style=flat-square"></a>
  <a href="README.en.md"><img alt="English" src="https://img.shields.io/badge/English-FF4F1F?style=flat-square"></a>
</div>

<div align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/logo-dark.svg">
    <source media="(prefers-color-scheme: light)" srcset="docs/images/logo-light.svg">
    <img alt="COS" src="docs/images/logo-light.svg" width="50%">
  </picture>
</div>

<div align="center">
  <h3>A ROS2 + CUDA blur pipeline with zero copies from camera to GPU node</h3>
</div>

<div align="center">
  <img alt="Version 1.0" src="https://img.shields.io/badge/version-1.0-FF4F1F?style=flat-square">
  <a href="LICENSE"><img alt="License: MIT" src="https://img.shields.io/badge/License-MIT-FF4F1F?style=flat-square"></a>
  <img alt="C++20" src="https://img.shields.io/badge/C++-20-00599C?style=flat-square&logo=cplusplus&logoColor=white">
  <img alt="CUDA GPU, Nsight" src="https://img.shields.io/badge/CUDA-GPU%20%7C%20Nsight-76B900?style=flat-square&logo=nvidia&logoColor=white">
  <img alt="ROS2 Humble, Jazzy" src="https://img.shields.io/badge/ROS2-Humble%20%7C%20Jazzy-22314E?style=flat-square&logo=ros&logoColor=white">
</div>

<br>

COS is a ROS2 pipeline that blurs 1920×1080 video with CUDA. The camera and GPU nodes share one process, so images move between them quickly, without being copied. On a Jetson Orin Nano (25W, clocks pinned) it runs at **125 FPS with about 4.6ms end-to-end latency and 0 dropped frames**.

> [!TIP]
> If you only need the blur, built on explicit CUDA streams, you can use the CUDA library **[cos_core](docs/en/library.md)** on its own, without ROS2.

## Quickstart

Requires ROS2 Humble or Jazzy, and OpenCV (`libopencv-dev`). Without CUDA, only the CPU node is built and the pipeline runs on the CPU.
- Local env : Humble
- Jetson testing env : Jazzy

> [!NOTE]
> On a Jetson, run `export PATH=/usr/local/cuda/bin:$PATH` before building. If `nvcc` (the NVIDIA CUDA compiler) is not found, the GPU node is not built.
>
> Install OpenCV with `sudo apt install libopencv-dev=4.6.0+dfsg-13.1ubuntu1`. Without the version, NVIDIA's 4.8 is selected and OpenCV development packages you already have may be removed.

Build the nodes (on Jazzy, replace `humble` with `jazzy`):
```bash
git clone https://github.com/ilfpns/Cos.git
cd Cos
source /opt/ros/humble/setup.bash
colcon build --base-paths src --symlink-install
source install/setup.bash
```

Launch with a video file or a webcam:

```bash
ros2 launch cos_blur main.launch.py path:=$HOME/input.mp4
ros2 launch cos_blur main.launch.py path:=/dev/video0
```

Launch arguments and parameters are listed in [Usage](docs/en/usage.md).

## Performance

Single-threaded CPU → GPU. See [Performance](docs/en/performance.md) for the measurement conditions.

| Camera period | End-to-end latency p50 | Processing time p50 | FPS | Dropped |
|---|---|---|---|---|
| 33ms | 154.8 → **4.7ms** | 101.2 → **3.1ms** | 9.6 → **30.3** | 68% → **0** |
| 16ms | 129.3 → **4.8ms** | 101.1 → **3.1ms** | 9.7 → **62.5** | 85% → **0** |
| 8ms | 117.6 → **4.6ms** | 100.9 → **2.9ms** | 9.6 → **125** | 92% → **0** |

## Features

- **No copy between the camera and GPU nodes**: both nodes run in one process and pass a pointer instead of the image. At an 8ms period, the time from camera to callback fell from 7.7–17.2ms to 0.1ms.
- **Separable blur**: the 11×11 blur is split into a horizontal and a vertical pass, cutting reads per pixel from 121 to 22.
- **Library independent of ROS2**: link `cos_core` with `find_package(cos_core)`, no ROS2 needed. Set the size and radius in `BlurConfig`.
- **Swappable kernel**: pass your own CUDA kernel to `BlurWorker` and it runs instead of the blur, with the same queue, streams and memory management. [How to use it](docs/en/library.md#custom-kernel)
- **Bounded queue**: when processing falls behind, the oldest frames are dropped so latency does not build up.
- **CPU fallback**: if the GPU node was not built, the launch file starts the CPU node instead.

## Using the library

Push RGB frames in and get blurred grayscale images back through a callback. See [Library](docs/en/library.md) for installation.

```cpp
#include <cos_core/blurWorker.hpp>
#include <iostream>

int main() {
    BlurConfig config;
    config.width = 1280;
    config.height = 720;
    config.radius = 7;

    BlurWorker blur(config, [](uint64_t id, std::vector<uint8_t> image) {
        std::cout << id << ": " << image.size() << " bytes\n";
    });

    std::vector<uint8_t> frame(1280 * 720 * 3);
    blur.push(0, frame);
    blur.finish();
}
```

## Documentation

- [Usage](docs/en/usage.md): preparing input, launch arguments, parameters, running CUDA only
- [Library](docs/en/library.md): installing `cos_core` and `BlurConfig`
- [Architecture](docs/en/architecture.md): nodes, CUDA pipeline, folders
- [Performance](docs/en/performance.md): measurement conditions and how the bottleneck was found

## Roadmap

- `cpuCompute` currently supports only 1920×1080; make its blur radius configurable
- Process frames whose image size changes at runtime
  
## Development environment

| Item | Value |
|---|---|
| Target board | Jetson Orin Nano, Ubuntu 24.04, ROS2 Jazzy, CUDA 13.2 |
| Development VM | MacBook (Apple Silicon) + UTM 5, Ubuntu 22.04 arm64, ROS2 Humble |
| CUDA-only runs | Google Colab |

## License

[MIT](LICENSE)
