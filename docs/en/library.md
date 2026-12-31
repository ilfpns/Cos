<div align="right">
  <a href="../library.md"><img alt="한국어" src="https://img.shields.io/badge/%ED%95%9C%EA%B5%AD%EC%96%B4-30363D?style=flat-square"></a>
  <a href="library.md"><img alt="English" src="https://img.shields.io/badge/English-FF4F1F?style=flat-square"></a>
</div>

# Using the library

`cos_core` does not depend on ROS2. Build it and install it wherever you like.

```bash
cmake -S src/cos_core -B build/cos_core -DCMAKE_INSTALL_PREFIX=$HOME/cos_core
cmake --build build/cos_core
cmake --install build/cos_core
```

In your own project, pass `-DCMAKE_PREFIX_PATH=$HOME/cos_core` and link it like this.

```cmake
find_package(cos_core REQUIRED)
target_link_libraries(my_app PRIVATE cos::core)
```

Push RGB frames into `BlurWorker` and blurred grayscale images come back through the callback.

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

| `BlurConfig` | Default | Description |
|---|---|---|
| `width`, `height` | None | Image size. Required |
| `radius` | `5` | Blur radius |
| `streamCount` | `3` | Number of overlapping streams. Each uses 8 bytes of GPU memory per pixel |
| `queueLimit` | `2` | Number of frames that may wait. 0 means none are dropped |

- The callback runs on the `BlurWorker` thread.
- An invalid config or a frame of the wrong size throws `std::invalid_argument`.
- A CUDA error during processing is thrown from the next `push()` or `finish()`.

## Custom kernel

Pass a function as the third argument of `BlurWorker` and it runs instead of the blur. Without it, the blur runs. The file containing the kernel must be a `.cu` file.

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

| `GpuFrame` | Description |
|---|---|
| `in` | RGB input, 3 bytes per pixel |
| `out` | Output, 1 byte per pixel |
| `temp` | Buffer for intermediate results, one `float` per pixel |
| `width`, `height` | Image size |
| `stream` | The stream to launch the kernel on. Always use this one |

- Only single-channel output is supported.
- An exception thrown by the function comes out of the next `push()` or `finish()`.
