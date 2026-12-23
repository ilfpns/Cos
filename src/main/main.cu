#include "main.hpp"
#include "deviceFunc/stream.cuh"

__host__ void hostCore() {
  cudaStream_t mainStream;

  int n = WIDTH * HEIGHT;
  int block = (n + THREAD - 1) / THREAD;

  cudaStreamCreate(&mainStream);
  firstKernel <<<block, THREAD, 0, mainStream>>> ();

  cudaStreamSynchronize(mainStream);
  cudaStreamDestroy(mainStream);

  std::cout << "Main core func ended" << std::endl;
}

int main() {
   std::vector<int> frame(1920 * 1080 * 3, 1268);
   hostCore();

  return 0;
}
