#ifndef CUDACHECK
#define CUDACHECK

#include <cuda_runtime.h>
#include <stdexcept>

inline void cudaCheck(cudaError_t error) {
    if (error != cudaSuccess) {
        throw std::runtime_error(cudaGetErrorString(error));
    }
}

#endif
