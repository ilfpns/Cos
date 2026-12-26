# COS

**CUDA stream을 겹쳐 돌려 1920×1080 영상을 처리하는 파이프라인**입니다. 여러 프레임의 복사와 연산을 동시에 진행해 GPU가 쉬는 시간을 줄입니다. 지금은 파일로 받은 프레임을 흑백 블러로 처리하며, 이후 ROS2 카메라 노드와 Jetson Orin Nano로 옮기는 것이 목표입니다.

![C++](https://img.shields.io/badge/C++-20-00599C?style=flat-square&logo=cplusplus&logoColor=white)
![CUDA](https://img.shields.io/badge/CUDA-GPU-76B900?style=flat-square&logo=nvidia&logoColor=white)
![CMake](https://img.shields.io/badge/CMake-3.20+-064F8C?style=flat-square&logo=cmake&logoColor=white)

---

## 결과

1920×1080 이미지 10프레임을 처리한 시간입니다. GPU 값은 3번 측정한 평균입니다.

| 작업 | CPU | GPU 1 stream | GPU 3 streams |
|---|---|---|---|
| 흑백 | 221.27 ms | 20.42 ms | **16.88 ms** |
| 흑백 + 블러 (11×11) | 308.58 ms | 34.30 ms | **16.93 ms** |

- 블러는 stream을 3개로 늘리자 처리 시간이 약 절반으로 줄었습니다.
- 흑백은 kernel이 너무 짧아 복사와 연산이 겹치지 않았고, 약 17%만 줄었습니다.
- GPU 결과와 CPU 결과의 픽셀 차이는 최대 1입니다.

![Nsight 타임라인](docs/nsight-timeline.png)

<sub>Nsight로 본 3 streams 타임라인. 블러(아래)에서는 한 stream이 연산하는 동안 다른 stream이 복사를 진행합니다. 표와는 별도로 실행한 기록입니다.</sub>

> Google Colab에서 측정했습니다. 블러 값은 kernel을 가로·세로로 나누기 전의 결과입니다.

---

## 구조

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

## 실행

NVIDIA GPU, CUDA Toolkit, CMake 3.20 이상이 필요합니다. GPU가 없다면 Google Colab의 GPU 런타임에서 실행할 수 있습니다.

```bash
git clone https://github.com/ilfpns/Cos.git
cd Cos
cmake -B build
cmake --build build
```

입력은 1920×1080 RGB 10프레임을 이어 붙인 `input.rgb`입니다. 이미지 한 장으로 만들 수 있습니다.

```bash
ffmpeg -loop 1 -i input.jpg -frames:v 10 -s 1920x1080 -pix_fmt rgb24 -f rawvideo input.rgb
./build/CUDA_ROS2
```

결과는 `output.gray`에 저장됩니다. PNG로 바꿔 확인합니다.

```bash
ffmpeg -f rawvideo -pix_fmt gray -s 1920x1080 -i output.gray output_%02d.png
```

---

## 진행 상황

- [x] stream 1개와 CPU 비교
- [x] stream 3개로 확장, Nsight로 overlap 확인
- [x] 블러 kernel을 가로·세로로 분리
- [x] 클래스, RAII, 스마트 포인터, 콜백으로 구조 정리
- [ ] 분리형 블러 성능 측정
- [ ] 스레드 적용
- [ ] ROS2 카메라 노드 연결
- [ ] Jetson Orin Nano에서 측정

## 개발 환경

| 항목 | 값 |
|---|---|
| 호스트 | MacBook (Apple Silicon) + UTM 5 (QEMU 가상화) |
| OS | Ubuntu 22.04.5 LTS arm64 (Server + ubuntu-desktop) |
| VM 사양 | RAM 8GB, CPU 4코어, 디스크 64GB (LVM 없음) |
| ROS2 | Humble (`ros-humble-desktop`, `ros-dev-tools`) |
| CUDA 실행 | Google Colab |
| 타깃 보드 | Jetson Orin Nano (JetPack 6, Ubuntu 22.04) |

공부한 내용은 [TIL](https://github.com/ilfpns/IL/tree/main/Projects/COS)에 정리하고 있습니다.
