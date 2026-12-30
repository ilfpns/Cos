# COS

**CUDA stream을 겹쳐 돌려 1920×1080 영상을 처리하는 파이프라인**입니다. 여러 프레임의 복사와 연산을 동시에 진행해 GPU 대기 시간을 줄입니다. 지금은 파일로 받은 프레임을 흑백 블러로 처리하며, 이후 ROS2 카메라 노드와 Jetson Orin Nano로 옮기는 것이 목표입니다.

![C++](https://img.shields.io/badge/C++-20-00599C?style=flat-square&logo=cplusplus&logoColor=white)
![CUDA](https://img.shields.io/badge/CUDA-GPU-76B900?style=flat-square&logo=nvidia&logoColor=white)
![CMake](https://img.shields.io/badge/CMake-3.20+-064F8C?style=flat-square&logo=cmake&logoColor=white)

---

## 구조

[![COS 블러 파이프라인 구조](docs/architecture.png)](docs/architecture.pdf)

![COS ROS2 노드 구조](docs/ros2_architecture.png)

프레임 `i`는 `i % 3`번 stream이 맡고, 각 stream은 아래 순서로 처리합니다.

```
frame → hostIn (pinned) → devIn → 가로 블러 → devTemp → 세로 블러 → devOut → hostOut (pinned) → result
```

| 구성 | 역할 |
|---|---|
| `BlurPipeline` | 프레임을 stream 3개에 돌아가며 넘기고, 끝난 프레임마다 콜백을 호출 |
| `FrameStream` | stream 하나와 버퍼를 소유. 생성자에서 할당하고 소멸자에서 해제 (RAII) |
| `horizontalKernel` | RGB를 흑백으로 바꾸면서 가로 방향 평균 |
| `verticalKernel` | 세로 방향 평균 |

- **Pinned memory**: `cudaMallocHost`로 할당해 `cudaMemcpyAsync`가 CPU를 막지 않게 했습니다.
- **분리형 블러**: 픽셀마다 121개를 읽던 11×11 블러를 가로 11개, 세로 11개로 나눴습니다.

```
src/main/
├─ main.cu              입력 읽기, 파이프라인 실행, 결과 저장
├─ main.hpp             해상도, stream 수, 블러 반경 설정
├─ pipeline/            BlurPipeline, FrameStream
└─ deviceFunc/          CUDA kernel
```

---

## 개발 환경

| 항목 | 값 |
|---|---|
| 호스트 | MacBook (Apple Silicon) + UTM 5 (QEMU 가상화) |
| OS | Ubuntu 22.04.5 LTS arm64 (Server + ubuntu-desktop) |
| VM 사양 | RAM 8GB, CPU 4코어, 디스크 64GB (LVM 없음) |
| ROS2 | Humble (`ros-humble-desktop`, `ros-dev-tools`) |
| CUDA 실행 | Google Colab |
| 타깃 보드 | Jetson Orin Nano (JetPack 6, Ubuntu 22.04) |
