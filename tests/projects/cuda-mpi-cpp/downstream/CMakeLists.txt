# Clear variables set in the host-config so we can test that they are inherited
# from the upstream project
foreach(_option MPI CUDA HIP OPENMP)
    unset(ENABLE_${_option} CACHE)
    unset(ENABLE_${_option})
endforeach()

cmake_minimum_required(VERSION 3.14)

project(cuda-mpi-cpp-user LANGUAGES CXX)

set(BLT_CXX_STD c++14 CACHE STRING "")
set(ENABLE_MPI On CACHE BOOL "")

# Load BLT
include(${BLT_SOURCE_DIR}/SetupBLT.cmake)

# Calling find_package sets up the TPL targets needed by the project
# in its argument.
find_package(cuda-mpi-cpp REQUIRED 
             NO_DEFAULT_PATH
             PATHS ${base_install_dir}/lib/cmake/cuda-mpi-cpp
             ${base_install_dir})

if (NOT TARGET cuda)
  message(FATAL_ERROR "Target cuda was not configured successfully during"
                      "downstream project configuration.")
endif()

# The downstream project also introduces mpi, so this target must 
# exist as well.
if (NOT TARGET mpi)
  message(FATAL_ERROR "Target MPI was not configured successfully during"
                      "downstream project configuration.")
endif()

get_target_property(mpi_compile_flags mpi INTERFACE_COMPILE_OPTIONS)
foreach(_flag IN LISTS mpi_compile_flags)
  if ("${_flag}" MATCHES "-pthread" AND NOT "${_flag}" MATCHES "CUDA")
    message(FATAL_ERROR "MPI compile flag '${_flag}' is not wrapped for CUDA. "
                        "MPI compile flags: ${mpi_compile_flags}")
  endif()
endforeach()

blt_add_executable(
    NAME hello-mpi-cuda
    SOURCES cuda-mpi-cpp-user.cpp
    DEPENDS_ON mpi cuda-mpi-cpp
)

target_include_directories(hello-mpi-cuda PUBLIC ${base_install_dir}/include)
