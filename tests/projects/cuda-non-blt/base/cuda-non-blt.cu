#include <cstdio>
#include <cuda_runtime.h>
#include "cuda-non-blt.cuh"

__global__ void kernel() { printf("Hello from the base project.\n"); }

void run_kernel()
{
  kernel<<<1, 1>>>();
  cudaDeviceSynchronize();
}
