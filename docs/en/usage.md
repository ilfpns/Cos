<div align="right">
  <a href="../usage.md"><img alt="한국어" src="https://img.shields.io/badge/%ED%95%9C%EA%B5%AD%EC%96%B4-30363D?style=flat-square"></a>
  <a href="usage.md"><img alt="English" src="https://img.shields.io/badge/English-FF4F1F?style=flat-square"></a>
</div>

# Usage

## Preparing input

How the input is read depends on `path`. Files loop back to the start when they reach the end.

| `path` | Input |
|---|---|
| `/dev/video0` | Webcam |
| `video.mp4`, etc. | Any video file OpenCV can read |
| `input.rgb` | Raw RGB frames, one after another. 1920×1080 by default |

Use `.rgb` when measuring performance, since it needs no video decoding.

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
| `path` | `~/input.rgb` | Input file or webcam |
| `period_ms` | `33` | Camera publishing period (ms), independent of the video's own FPS |
| `width`, `height` | `0` | Image size. 0 keeps the original size. Used only by `gpuIntra`; `cpuCompute` always gets 1920×1080 |
| `compute` | Chosen automatically | `gpuIntra` or `cpuCompute` |
| `use_camera` | `true` | If `false`, `camera` is not started |
| `image_topic` | `image_raw` | Input image topic |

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

### Connecting another camera

If you already have a camera node that publishes `sensor_msgs/Image`, connect its topic directly.

```bash
ros2 launch cos_blur main.launch.py compute:=gpuIntra use_camera:=false image_topic:=/camera/image_raw
```

- `gpuIntra` accepts `rgb8` and `bgr8`. The size is taken from the first frame.
- `cpuCompute` is a baseline: it accepts only 1920×1080 `rgb8`, and only from cameras that publish as `reliable`.
- If the camera node runs in another process, images are copied and latency is higher than in [Performance](performance.md).
- If `frame_id` is not a number, `measure` does not count drops and prints `unknown`.

### Before measuring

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
