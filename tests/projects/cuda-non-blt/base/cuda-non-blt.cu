#include <cstdlib>
#include <cstdio>
#include <cuda_runtime.h>
#include "cuda-non-blt.cuh"

__global__ void kernel() { printf("Hello from the base project.\n"); }

void run_kernel()
{
  kernel<<<1, 1>>>();
  cudaError_t result = cudaGetLastError();
  if (result != cudaSuccess)
  {
    std::fprintf(stderr, "CUDA kernel launch failed: %s\n", cudaGetErrorString(result));
    std::exit(EXIT_FAILURE);
  }

  result = cudaDeviceSynchronize();
  if (result != cudaSuccess)
  {
    std::fprintf(stderr, "CUDA device synchronization failed: %s\n", cudaGetErrorString(result));
    std::exit(EXIT_FAILURE);
  }
}
