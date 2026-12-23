#include "main.hpp"

int main() {
    int n = 0;
    cudaGetDeviceCount(&n);
    std::cout << "GPU: " << n << "\n";
    return 0;
}
