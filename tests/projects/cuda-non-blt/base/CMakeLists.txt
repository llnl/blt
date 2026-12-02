cmake_minimum_required(VERSION 3.14)

project(cuda-non-blt LANGUAGES CXX)

# Load BLT
include(${BLT_SOURCE_DIR}/SetupBLT.cmake)

# Add third-party library setup files to the project's installation
# directory.
blt_install_tpl_setups(DESTINATION lib/cmake/${PROJECT_NAME})

# Add the base library with its single source file and header file.
blt_add_library(
  NAME cuda-non-blt
  SOURCES cuda-non-blt.cu
  HEADERS cuda-non-blt.cuh
  DEPENDS_ON blt::cuda)

# Add the header file to the installation.
install(FILES cuda-non-blt.cuh DESTINATION include)

# Install the header along with the necessary cmake files.
install(TARGETS cuda-non-blt
  EXPORT cuda-non-blt-targets)

# Install the *-config.cmake file, which will include `BLTSetupTargets` 
# when a downstream project calls `find_package` on this library.
install(FILES
  ${PROJECT_SOURCE_DIR}/cuda-non-blt-config.cmake
  DESTINATION lib/cmake/cuda-non-blt)

install(EXPORT cuda-non-blt-targets
    DESTINATION  lib/cmake/cuda-non-blt)
