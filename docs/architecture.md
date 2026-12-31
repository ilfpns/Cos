<div align="right">
  <a href="architecture.md"><img alt="한국어" src="https://img.shields.io/badge/%ED%95%9C%EA%B5%AD%EC%96%B4-FF4F1F?style=flat-square"></a>
  <a href="en/architecture.md"><img alt="English" src="https://img.shields.io/badge/English-30363D?style=flat-square"></a>
</div>

# 구조

## ROS2 노드

![COS ROS2 노드 구조](ros2_architecture.png)

그림의 측정값과 `blur.launch.py`, `intra.launch.py`는 라이브러리로 분리하기 전인 커밋 `31d3ffb` 기준입니다. 지금은 `main.launch.py` 하나로 실행하고, "합친 후" 구조를 씁니다.

| 실행 파일 | 역할 |
|---|---|
| `camera` | 웹캠이나 파일에서 읽은 프레임을 `image_raw`로 발행 |
| `cpuCompute` | CPU 단일 스레드 블러 (비교 기준) |
| `gpuIntra` | `Camera`와 `gpuWorker` 노드를 한 프로세스에서 실행. 받는 스레드와 처리 스레드를 나누고 stream 3개를 사용. 큐는 최대 2장이며 밀리면 오래된 것부터 버림 |
| `measure` | `image_blur`를 받아 300장마다 지연 p50, p99, FPS, 누락을 출력 |

두 토픽 모두 `sensor_msgs/Image`를 쓰고, QoS는 `KeepLast(2)`, `reliable`입니다.

## CUDA 파이프라인

[![COS 블러 파이프라인 구조](architecture.png)](architecture.pdf)

ROS2를 붙이기 전에 그린 그림입니다. "예정"으로 표시된 ROS2 토픽은 지금 연결되어 있고, consumer 스레드는 `main`이 아니라 `BlurWorker`가 만든 스레드입니다.

프레임 `i`는 `i % 3`번 stream이 맡고, 각 stream은 아래 순서로 처리합니다.

```
frame → hostIn (pinned) → devIn → 가로 블러 → devTemp → 세로 블러 → devOut → hostOut (pinned) → result
```

| 구성 | 역할 |
|---|---|
| `BlurWorker` | 프레임을 큐에 받아 별도 스레드에서 `BlurPipeline`에 넘김 |
| `BlurPipeline` | 프레임을 stream 3개에 돌아가며 넘기고, 끝난 프레임마다 콜백을 호출 |
| `FrameStream` | stream 하나와 버퍼를 소유. 생성자에서 할당하고 소멸자에서 해제 (RAII) |
| `horizontalKernel` | RGB를 흑백으로 바꾸면서 가로 방향 평균 |
| `verticalKernel` | 세로 방향 평균 |

- **Pinned memory**: `cudaMallocHost`로 할당해 `cudaMemcpyAsync`가 CPU를 막지 않게 했습니다.
- **분리형 블러**: 픽셀마다 121개를 읽던 11×11 블러를 가로 11개, 세로 11개로 나눴습니다.
- **Stream 겹치기**: 한 stream이 연산하는 동안 다른 stream이 복사합니다. 분리형으로 바꾸기 전 블러에서 stream 1개 대비 처리 시간이 약 50% 줄었습니다. 효과는 파일처럼 프레임을 연달아 넣을 때 나옵니다. [ROS2 측정](performance.md)에서는 처리 시간(약 3ms)이 카메라 주기보다 짧아 stream이 겹칠 일이 거의 없습니다.

## 폴더

```
src/
├─ cos_core/            CUDA 라이브러리 (ROS 의존 없음)
│  ├─ include/cos_core/ 공개 헤더. 설정은 blurConfig.hpp의 BlurConfig
│  ├─ src/              BlurWorker, BlurPipeline, FrameStream, CUDA kernel
│  └─ examples/         fileBlur.cu: 파일 입력으로 파이프라인만 실행
└─ cos_ros/             ROS2 패키지 (이름은 cos_blur)
   ├─ launch/           main.launch.py
   └─ src/              노드 구현과 main
      └─ header/        노드 선언
```
