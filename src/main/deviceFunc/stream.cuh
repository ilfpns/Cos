#ifndef STREAM
#define STREAM

#include <cstdint>

__global__ void imageFilterKernel(uint8_t* deviceInMem, uint8_t* deviceOutMem, int num);


#endif
