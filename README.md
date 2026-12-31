<div align="right">
  <a href="README.md"><img alt="한국어" src="https://img.shields.io/badge/%ED%95%9C%EA%B5%AD%EC%96%B4-FF4F1F?style=flat-square"></a>
  <a href="README.en.md"><img alt="English" src="https://img.shields.io/badge/English-30363D?style=flat-square"></a>
</div>

<div align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/logo-dark.svg">
    <source media="(prefers-color-scheme: light)" srcset="docs/images/logo-light.svg">
    <img alt="COS" src="docs/images/logo-light.svg" width="50%">
  </picture>
</div>

<div align="center">
  <h3>카메라에서 GPU 노드까지 복사 없이 넘기는 ROS2 + CUDA 블러 파이프라인</h3>
</div>

<div align="center">
  <img alt="Version 1.0" src="https://img.shields.io/badge/version-1.0-FF4F1F?style=flat-square">
  <a href="LICENSE"><img alt="License: MIT" src="https://img.shields.io/badge/License-MIT-FF4F1F?style=flat-square"></a>
  <img alt="C++20" src="https://img.shields.io/badge/C++-20-00599C?style=flat-square&logo=cplusplus&logoColor=white">
  <img alt="CUDA GPU, Nsight" src="https://img.shields.io/badge/CUDA-GPU%20%7C%20Nsight-76B900?style=flat-square&logo=nvidia&logoColor=white">
  <img alt="ROS2 Humble, Jazzy" src="https://img.shields.io/badge/ROS2-Humble%20%7C%20Jazzy-22314E?style=flat-square&logo=ros&logoColor=white">
</div>

<br>

COS는 1920×1080 영상을 CUDA로 블러 처리하는 ROS2 파이프라인입니다. 카메라와 GPU 노드를 한 프로세스에 두어 둘 사이에서 이미지를 복사하지 않고 빠르게 처리합니다. Jetson Orin Nano(25W, clock 고정)에서 **125 FPS, 전체 지연 약 4.6ms, 누락 0**으로 동작합니다.

> [!TIP]
> ROS2 없이 CUDA explicit stream기반 Blur기능만 필요하다면 CUDA 라이브러리 **[cos_core](docs/library.md)** 를 따로 사용할 수 있습니다.

## 빠른 시작

ROS2 Humble 또는 Jazzy와 OpenCV(`libopencv-dev`)가 필요합니다. CUDA가 없으면 CPU 노드만 빌드하고 CPU로 실행합니다.
- Local env : Humble
- Jetson testing env : Jazzy

> [!NOTE]
> Jetson에서는 빌드 전에 `export PATH=/usr/local/cuda/bin:$PATH`를 실행하세요. `nvcc (Nvidia CUDA compiler)`를 찾지 못하면 GPU 노드를 빌드하지 않습니다.
>
> OpenCV는 `sudo apt install libopencv-dev=4.6.0+dfsg-13.1ubuntu1`로 설치하세요. 버전을 빼면 NVIDIA의 4.8이 선택되면서 이미 설치된 OpenCV 개발 패키지가 지워질 수 있습니다.

기본 노드 빌드 명령어 (Jazzy라면 `humble`을 `jazzy`로 바꿉니다)
```bash
git clone https://github.com/ilfpns/Cos.git
cd Cos
source /opt/ros/humble/setup.bash
colcon build --base-paths src --symlink-install
source install/setup.bash
```

영상 파일이나 웹캠을 넣어 실행합니다.

```bash
ros2 launch cos_blur main.launch.py path:=$HOME/input.mp4
ros2 launch cos_blur main.launch.py path:=/dev/video0
```

실행 인자와 파라미터는 [실행 문서](docs/usage.md)에 있습니다.

## 성능

CPU 단일 스레드 → GPU 비교입니다. 측정 조건은 [성능 문서](docs/performance.md)에 있습니다.

| 카메라 주기 | 전체 지연 p50 | 처리 시간 p50 | FPS | 누락 |
|---|---|---|---|---|
| 33ms | 154.8 → **4.7ms** | 101.2 → **3.1ms** | 9.6 → **30.3** | 68% → **0** |
| 16ms | 129.3 → **4.8ms** | 101.1 → **3.1ms** | 9.7 → **62.5** | 85% → **0** |
| 8ms | 117.6 → **4.6ms** | 100.9 → **2.9ms** | 9.6 → **125** | 92% → **0** |

## 특징

- **카메라와 GPU 노드 사이 복사 없음**: 두 노드를 한 프로세스에 두고 이미지 대신 주소만 넘깁니다. 8ms 주기에서 카메라부터 콜백까지 7.7~17.2ms 걸리던 구간이 0.1ms로 줄었습니다.
- **분리형 블러**: 11×11 블러를 가로와 세로로 나눠, 픽셀마다 읽는 값이 121개에서 22개로 줄었습니다.
- **ROS2와 분리된 라이브러리**: `cos_core`는 ROS2 없이 `find_package(cos_core)`로 연결합니다. 크기와 반경은 `BlurConfig`로 정합니다.
- **바꿔 끼우는 커널**: 직접 만든 CUDA 커널을 `BlurWorker`에 넘기면 블러 대신 실행합니다. 큐, stream, 메모리 관리는 그대로 씁니다. [사용법](docs/library.md#커스텀-커널)
- **밀리지 않는 큐**: 처리가 늦어지면 오래된 프레임부터 버려 지연이 쌓이지 않게 합니다.
- **CPU로도 실행**: GPU 노드가 없으면 launch 파일이 CPU 노드를 대신 띄웁니다.

## 라이브러리로 쓰기

RGB 프레임을 넣으면 흑백 블러 결과가 콜백으로 나옵니다. 설치 방법은 [라이브러리 문서](docs/library.md)에 있습니다.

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

## 문서

- [실행](docs/usage.md): 입력 준비, launch 인자, 파라미터, CUDA만 실행하기
- [라이브러리](docs/library.md): `cos_core` 설치와 `BlurConfig`
- [구조](docs/architecture.md): 노드, CUDA 파이프라인, 폴더
- [성능](docs/performance.md): 측정 조건과 병목을 찾은 과정

## 업데이트 계획 

- `cpuCompute`는 1920×1080만 지원하고, `cpuCompute`의 블러 반경 가변 인자 도입
- 실행 중 바뀌는 이미지 크기에 따른 프레임은 처리
  
## 개발 환경

| 항목 | 값 |
|---|---|
| 타깃 보드 | Jetson Orin Nano, Ubuntu 24.04, ROS2 Jazzy, CUDA 13.2 |
| 개발 VM | MacBook (Apple Silicon) + UTM 5, Ubuntu 22.04 arm64, ROS2 Humble |
| CUDA 단독 실행 | Google Colab |

## 라이선스

[MIT](LICENSE)

---

COS를 만들며 공부한 내용과 회고는 [TIL](https://sky-flame-36c.notion.site/TIL-4479cbe3309080469adbd705dda8378b)에 정리했습니다.
