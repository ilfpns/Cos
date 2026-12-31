<div align="right">
  <a href="library.md"><img alt="한국어" src="https://img.shields.io/badge/%ED%95%9C%EA%B5%AD%EC%96%B4-FF4F1F?style=flat-square"></a>
  <a href="en/library.md"><img alt="English" src="https://img.shields.io/badge/English-30363D?style=flat-square"></a>
</div>

# 라이브러리로 쓰기

`cos_core`는 ROS2에 의존하지 않습니다. 빌드하고 원하는 위치에 설치합니다.

```bash
cmake -S src/cos_core -B build/cos_core -DCMAKE_INSTALL_PREFIX=$HOME/cos_core
cmake --build build/cos_core
cmake --install build/cos_core
```

사용하는 쪽에서는 `-DCMAKE_PREFIX_PATH=$HOME/cos_core`를 넘기고 아래처럼 연결합니다.

```cmake
find_package(cos_core REQUIRED)
target_link_libraries(my_app PRIVATE cos::core)
```

`BlurWorker`에 RGB 프레임을 넣으면 흑백 블러 결과가 콜백으로 나옵니다.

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

| `BlurConfig` | 기본값 | 설명 |
|---|---|---|
| `width`, `height` | 없음 | 이미지 크기. 반드시 넣어야 함 |
| `radius` | `5` | 블러 반경 |
| `streamCount` | `3` | 겹쳐 돌릴 stream 수. GPU 메모리를 stream마다 픽셀당 8바이트 사용 |
| `queueLimit` | `2` | 대기할 프레임 수. 0이면 버리지 않음 |

- 콜백은 `BlurWorker`의 스레드에서 호출됩니다.
- 잘못된 설정이나 크기가 다른 프레임은 `std::invalid_argument`를 던집니다.
- 처리 중에 난 CUDA 에러는 다음 `push()`나 `finish()`에서 예외로 나옵니다.

## 커스텀 커널

`BlurWorker`의 세 번째 인자로 함수를 넘기면 블러 대신 그 함수를 실행합니다. 넘기지 않으면 블러를 실행합니다. 커널이 들어가는 파일은 `.cu`여야 합니다.

```cpp
#include <cuda_runtime.h>
#include <cos_core/blurWorker.hpp>

__global__ void invertKernel(const uint8_t* in, uint8_t* out, int width, int height) {
    int i = blockIdx.x * blockDim.x + threadIdx.x;
    if (i < width * height) {
        out[i] = 255 - in[i * 3];
    }
}

void runInvert(const GpuFrame& f) {
    int block = (f.width * f.height + 255) / 256;
    invertKernel<<<block, 256, 0, f.stream>>>(f.in, f.out, f.width, f.height);
}
```

```cpp
BlurWorker worker(config, onFrame, runInvert);
```

| `GpuFrame` | 설명 |
|---|---|
| `in` | 입력 RGB. 픽셀당 3바이트 |
| `out` | 출력. 픽셀당 1바이트 |
| `temp` | 중간 결과용 버퍼. 픽셀당 `float` 하나 |
| `width`, `height` | 이미지 크기 |
| `stream` | 커널을 실행할 stream. 반드시 이 stream을 써야 함 |

- 출력은 흑백 한 채널만 지원합니다.
- 함수에서 던진 예외는 다음 `push()`나 `finish()`에서 나옵니다.
