# Clear variables set in the host-config so we can test that they are inherited
# from the upstream project
foreach(_option MPI CUDA HIP OPENMP)
    unset(ENABLE_${_option} CACHE)
    unset(ENABLE_${_option})
endforeach()

# This project does not use BLT. It enables CUDA itself without setting the host
# compiler, and then loads the BLT targets through the config of the base project.
unset(CMAKE_CUDA_HOST_COMPILER CACHE)
unset(CMAKE_CUDA_HOST_COMPILER)

cmake_minimum_required(VERSION 3.18)

project(cuda-non-blt-user LANGUAGES CXX CUDA)

find_package(cuda-non-blt REQUIRED
  NO_DEFAULT_PATH
  PATHS ${base_install_dir}/lib/cmake/cuda-non-blt
  ${base_install_dir})

if (NOT TARGET blt::cuda)
  message(FATAL_ERROR "Target blt::cuda was not configured successfully during "
                      "downstream project configuration.")
endif()

add_executable(hello-cuda cuda-non-blt-user.cpp)
target_link_libraries(hello-cuda PRIVATE cuda-non-blt)
target_include_directories(hello-cuda PRIVATE ${base_install_dir}/include)
