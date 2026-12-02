This test creates a base library requiring CUDA with BLT, then a downstream project that
does not use BLT. The downstream project enables CUDA itself, without setting
`CMAKE_CUDA_HOST_COMPILER`, before `find_package` loads the BLT targets from the installed
config of the base library. Configuring the downstream project must not fail.
