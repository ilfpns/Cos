<div align="right">
  <a href="usage.md"><img alt="한국어" src="https://img.shields.io/badge/%ED%95%9C%EA%B5%AD%EC%96%B4-FF4F1F?style=flat-square"></a>
  <a href="en/usage.md"><img alt="English" src="https://img.shields.io/badge/English-30363D?style=flat-square"></a>
</div>

# 실행

## 입력 준비

`path`에 넣은 값에 따라 읽는 방법이 달라집니다. 파일은 끝까지 읽으면 처음부터 반복합니다.

| `path` | 입력 |
|---|---|
| `/dev/video0` | 웹캠 |
| `video.mp4` 등 | OpenCV가 읽을 수 있는 영상 파일 |
| `input.rgb` | RGB 프레임을 그대로 이어 붙인 파일. 기본 크기는 1920×1080 |

성능을 잴 때는 영상 디코딩이 필요 없는 `.rgb`를 씁니다.

```bash
ffmpeg -i input.mp4 -s 1920x1080 -pix_fmt rgb24 -f rawvideo ~/input.rgb
```

## ROS2

```bash
source /opt/ros/$ROS_DISTRO/setup.bash
colcon build --base-paths src --symlink-install
source install/setup.bash
```

CUDA가 없거나 `nvcc`가 `PATH`에 없으면 `gpuIntra`는 빌드하지 않습니다. Jetson에서는 빌드 전에 `export PATH=/usr/local/cuda/bin:$PATH`를 실행합니다. 실행할 때 `gpuIntra`가 있으면 GPU로, 없으면 CPU로 처리합니다.

```bash
ros2 launch cos_blur main.launch.py
ros2 launch cos_blur main.launch.py period_ms:=8
ros2 launch cos_blur main.launch.py compute:=cpuCompute
```

| 인자 | 기본값 | 설명 |
|---|---|---|
| `path` | `~/input.rgb` | 입력 파일 또는 웹캠 |
| `period_ms` | `33` | 카메라 발행 주기 (ms). 영상의 원래 FPS와는 상관없음 |
| `width`, `height` | `0` | 이미지 크기. 0이면 원본 크기. `gpuIntra`에서만 쓰고, `cpuCompute`는 항상 1920×1080으로 맞춤 |
| `compute` | 자동 선택 | `gpuIntra` 또는 `cpuCompute` |
| `use_camera` | `true` | `false`면 `camera`를 띄우지 않음 |
| `image_topic` | `image_raw` | 입력 이미지 토픽 |

GPU 설정은 `gpuIntra`를 직접 실행할 때 바꿀 수 있습니다.

```bash
ros2 run cos_blur gpuIntra --ros-args -p path:=$HOME/input.rgb -p radius:=7
```

| 파라미터 | 기본값 | 설명 |
|---|---|---|
| `radius` | `5` | 블러 반경. `2 × radius + 1`개를 평균 |
| `stream_count` | `3` | 겹쳐 돌릴 stream 수 |
| `queue_limit` | `2` | 대기할 프레임 수. 넘으면 오래된 것부터 버리고, 0이면 제한 없음 |

입력 파일이 없거나 GPU 처리에 실패하면 노드는 이유를 출력하고 종료 코드 1로 끝납니다. launch로 실행했다면 나머지 노드도 함께 종료하지만, `ros2 launch`의 종료 코드는 0입니다.

### 다른 카메라 연결

`sensor_msgs/Image`를 발행하는 카메라 노드가 있다면 그 토픽을 바로 연결할 수 있습니다.

```bash
ros2 launch cos_blur main.launch.py compute:=gpuIntra use_camera:=false image_topic:=/camera/image_raw
```

- `gpuIntra`는 `rgb8`과 `bgr8`을 받습니다. 크기는 첫 프레임에 맞춥니다.
- `cpuCompute`는 비교용이라 1920×1080 `rgb8`만 받고, `reliable`로 발행하는 카메라만 연결됩니다.
- 카메라 노드가 다른 프로세스에 있으면 이미지 복사가 생겨 [성능 문서](performance.md)의 지연보다 느려집니다.
- `frame_id`가 숫자가 아니면 `measure`는 누락을 세지 않고 `unknown`으로 표시합니다.

### 측정 준비

Jetson에서 측정할 때는 먼저 clock을 고정합니다.

```bash
sudo jetson_clocks
```

## CUDA만 실행

ROS2 없이 파이프라인만 실행합니다. 현재 폴더의 `input.rgb`를 읽어 `output.gray`로 저장합니다.

```bash
cmake -S . -B build/cuda
cmake --build build/cuda
./build/cuda/CUDA_ROS2
```
