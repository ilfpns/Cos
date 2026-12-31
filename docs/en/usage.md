<div align="right">
  <a href="../usage.md"><img alt="한국어" src="https://img.shields.io/badge/%ED%95%9C%EA%B5%AD%EC%96%B4-30363D?style=flat-square"></a>
  <a href="usage.md"><img alt="English" src="https://img.shields.io/badge/English-FF4F1F?style=flat-square"></a>
</div>

# Usage

## Preparing input

The input is a file of raw 1920×1080 RGB frames, one after another. It loops back to the start when it reaches the end.

```bash
ffmpeg -i input.mp4 -s 1920x1080 -pix_fmt rgb24 -f rawvideo ~/input.rgb
```

## ROS2

```bash
source /opt/ros/$ROS_DISTRO/setup.bash
colcon build --base-paths src --symlink-install
source install/setup.bash
```

`gpuIntra` is not built if CUDA is missing or `nvcc` is not in `PATH`. On a Jetson, run `export PATH=/usr/local/cuda/bin:$PATH` before building. At launch, the GPU is used if `gpuIntra` exists, and the CPU otherwise.

```bash
ros2 launch cos_blur main.launch.py
ros2 launch cos_blur main.launch.py period_ms:=8
ros2 launch cos_blur main.launch.py compute:=cpuCompute
```

| Argument | Default | Description |
|---|---|---|
| `path` | `~/input.rgb` | Input file |
| `period_ms` | `33` | Camera publishing period (ms) |
| `compute` | Chosen automatically | `gpuIntra` or `cpuCompute` |

To change the GPU settings, run `gpuIntra` directly.

```bash
ros2 run cos_blur gpuIntra --ros-args -p path:=$HOME/input.rgb -p radius:=7
```

| Parameter | Default | Description |
|---|---|---|
| `radius` | `5` | Blur radius. Averages `2 × radius + 1` values per pass |
| `stream_count` | `3` | Number of overlapping streams |
| `queue_limit` | `2` | Number of frames that may wait. Beyond that the oldest are dropped; 0 means no limit |

If the input file is missing or GPU processing fails, the node prints the reason and exits with code 1. Under launch, the other nodes stop too, but `ros2 launch` itself exits with code 0.

Pin the clocks before measuring on a Jetson.

```bash
sudo jetson_clocks
```

## Running CUDA only

Runs just the pipeline, without ROS2. It reads `input.rgb` from the current folder and writes `output.gray`.

```bash
cmake -S . -B build/cuda
cmake --build build/cuda
./build/cuda/CUDA_ROS2
```
