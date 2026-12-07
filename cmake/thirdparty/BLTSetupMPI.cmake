# Copyright (c) Lawrence Livermore National Security, LLC and other
# BLT Project Developers. See the top-level LICENSE file for details
#
# SPDX-License-Identifier: (BSD-3-Clause)

################################
# MPI
################################

if (NOT MPIEXEC_EXECUTABLE AND MPIEXEC)
    set(MPIEXEC_EXECUTABLE ${MPIEXEC} CACHE PATH "" FORCE)
endif()

set(_mpi_includes_suffix "INCLUDE_DIRS")
set(_mpi_compile_flags_suffix "COMPILE_OPTIONS")

set(_mpi_compile_flags )
set(_mpi_includes )
set(_mpi_libraries )
set(_mpi_link_flags )
set(_cuda_host_flag_prefix "")

if(BLT_ENABLE_CUDA AND "${CMAKE_CUDA_COMPILER}" MATCHES "nvcc")
    set(_cuda_host_flag_prefix "-Xcompiler=")
endif()


if(BLT_ENABLE_FIND_MPI)
    message(STATUS "FindMPI Enabled  (ENABLE_FIND_MPI == ON)")
else()
    message(STATUS "FindMPI Disabled (ENABLE_FIND_MPI == OFF) ")
endif()


if (BLT_ENABLE_FIND_MPI)
    find_package(MPI REQUIRED)

    #-------------------
    # Merge found MPI info and remove duplication
    #-------------------

    #-------------------
    # Compile flags
    #-------------------
    set(_c_flag ${MPI_C_${_mpi_compile_flags_suffix}})
    if (_c_flag AND BLT_ENABLE_CUDA)
        list(APPEND _mpi_compile_flags
                    $<$<NOT:$<COMPILE_LANGUAGE:CUDA>>:${_c_flag}>
                    $<$<COMPILE_LANGUAGE:CUDA>:${_cuda_host_flag_prefix}${_c_flag}>)
    else()
        list(APPEND _mpi_compile_flags ${_c_flag})
    endif()

    set(_cxx_flag ${MPI_CXX_${_mpi_compile_flags_suffix}})
    if (_cxx_flag AND NOT "${_c_flag}" STREQUAL "${_cxx_flag}")
        if (BLT_ENABLE_CUDA)
            list(APPEND _mpi_compile_flags
            $<$<NOT:$<COMPILE_LANGUAGE:CUDA>>:${_cxx_flag}>
            $<$<COMPILE_LANGUAGE:CUDA>:${_cuda_host_flag_prefix}${_cxx_flag}>)
        else()
            list(APPEND _mpi_compile_flags ${_cxx_flag})
        endif()
    endif()

    if (BLT_ENABLE_FORTRAN)
        set(_f_flag ${MPI_Fortran_${_mpi_compile_flags_suffix}})
        if (_f_flag AND NOT "${_c_flag}" STREQUAL "${_f_flag}")
            list(APPEND _mpi_compile_flags "$<$<COMPILE_LANGUAGE:Fortran>:${_f_flag}>")
        endif()
    endif()
    unset(_c_flag)
    unset(_cxx_flag)
    unset(_f_flag)

    #-------------------
    # Include paths
    #-------------------
    list(APPEND _mpi_includes ${MPI_C_${_mpi_includes_suffix}}
                              ${MPI_CXX_${_mpi_includes_suffix}})
    if (BLT_ENABLE_FORTRAN)
        list(APPEND _mpi_includes ${MPI_Fortran_${_mpi_includes_suffix}})
    endif()
    blt_list_remove_duplicates(TO _mpi_includes)

    #-------------------
    # Link flags
    #-------------------
    set(_mpi_link_flags ${MPI_C_LINK_FLAGS})
    if (NOT "${MPI_C_LINK_FLAGS}" STREQUAL "${MPI_CXX_LINK_FLAGS}")
        list(APPEND _mpi_link_flags ${MPI_CXX_LINK_FLAGS})
    endif()
    if (BLT_ENABLE_FORTRAN)
        if ((NOT "${MPI_C_LINK_FLAGS}" STREQUAL "${MPI_Fortran_LINK_FLAGS}") AND
            (NOT "${MPI_CXX_LINK_FLAGS}" STREQUAL "${MPI_Fortran_LINK_FLAGS}"))
            list(APPEND _mpi_link_flags ${MPI_Fortran_LINK_FLAGS})
        endif()
    endif()

    # Selectively remove set of known locations of spaces
    string(REPLACE " -Wl"      ";-Wl"       _mpi_link_flags "${_mpi_link_flags}")
    string(REPLACE " -L"       ";-L"        _mpi_link_flags "${_mpi_link_flags}")
    string(REPLACE " -pthread" ";-pthread"  _mpi_link_flags "${_mpi_link_flags}")

    #-------------------
    # Libraries
    #-------------------
    set(_mpi_libraries ${MPI_C_LIBRARIES} ${MPI_CXX_LIBRARIES})
    if (BLT_ENABLE_FORTRAN)
        list(APPEND _mpi_libraries ${MPI_Fortran_LIBRARIES})
    endif()
    blt_list_remove_duplicates(TO _mpi_libraries)
endif()

# Allow users to override CMake's FindMPI
if (BLT_MPI_COMPILE_FLAGS)
    set(_mpi_compile_flags ${BLT_MPI_COMPILE_FLAGS})
endif()
if (BLT_MPI_INCLUDES)
    set(_mpi_includes ${BLT_MPI_INCLUDES})
endif()
if (BLT_MPI_LIBRARIES)
    set(_mpi_libraries ${BLT_MPI_LIBRARIES})
endif()
if (BLT_MPI_LINK_FLAGS)
    set(_mpi_link_flags ${BLT_MPI_LINK_FLAGS})
endif()

#
# To make sure that de-duping doesn't undermine our MPI flags
# use a string with SHELL: prefix
#
string(REPLACE ";" " " _mpi_link_flags "${_mpi_link_flags}")
set(_mpi_link_flags "SHELL:${_mpi_link_flags}")

message(STATUS "MPI Executable:       ${MPIEXEC_EXECUTABLE}")
message(STATUS "MPI Num Proc Flag:    ${MPIEXEC_NUMPROC_FLAG}")
message(STATUS "MPI Command Append:   ${BLT_MPI_COMMAND_APPEND}")

if (BLT_ENABLE_FORTRAN)
    # Determine if we should use fortran mpif.h header or fortran mpi module
    find_path(mpif_path
        NAMES "mpif.h"
        PATHS ${_mpi_includes}
        NO_DEFAULT_PATH
        )

    if(mpif_path)
        set(MPI_Fortran_USE_MPIF ON CACHE PATH "")
        message(STATUS "Using MPI Fortran header: mpif.h")
    else()
        set(MPI_Fortran_USE_MPIF OFF CACHE PATH "")
        message(STATUS "Using MPI Fortran module: mpi.mod")
    endif()
endif()

# An ALIAS of a non-global imported target requires CMake 3.18
set(_blt_mpi_is_global OFF)
if(NOT BLT_EXPORT_THIRDPARTY AND CMAKE_VERSION VERSION_LESS "3.18.0")
    set(_blt_mpi_is_global ON)
endif()

set(_blt_mpi_use_cmake_targets FALSE)
if(BLT_ENABLE_FIND_MPI AND NOT BLT_MPI_COMPILE_FLAGS AND NOT BLT_MPI_INCLUDES
   AND NOT BLT_MPI_LIBRARIES AND NOT BLT_MPI_LINK_FLAGS)
    set(_blt_mpi_use_cmake_targets TRUE)
endif()

if(_blt_mpi_use_cmake_targets)
    blt_import_library(NAME          mpi
                       EXPORTABLE    ${BLT_EXPORT_THIRDPARTY}
                       GLOBAL        ${_blt_mpi_is_global})

    set(_blt_mpi_targets)
    foreach(_lang C CXX)
        if(TARGET MPI::MPI_${_lang})
            list(APPEND _blt_mpi_targets MPI::MPI_${_lang})
        endif()
    endforeach()

    foreach(_tgt IN LISTS _blt_mpi_targets)
        _blt_copy_usage_requirements(TO mpi FROM ${_tgt})
    endforeach()

    # FindMPI applies MPI_Fortran's compile options to every language, which
    # breaks C/C++ compiles for MPIs with Fortran-only flags
    if(BLT_ENABLE_FORTRAN AND TARGET MPI::MPI_Fortran)
        _blt_copy_usage_requirements(TO mpi FROM MPI::MPI_Fortran COMPILE_LANGUAGE Fortran)
        list(APPEND _blt_mpi_targets "MPI::MPI_Fortran (compile options for Fortran sources only)")
    endif()

    message(STATUS "BLT MPI target uses:   ${_blt_mpi_targets}")
    unset(_blt_mpi_targets)
else()
    message(STATUS "BLT MPI Compile Flags:  ${_mpi_compile_flags}")
    message(STATUS "BLT MPI Include Paths:  ${_mpi_includes}")
    message(STATUS "BLT MPI Libraries:      ${_mpi_libraries}")
    message(STATUS "BLT MPI Link Flags:     ${_mpi_link_flags}")

    blt_import_library(NAME          mpi
                       INCLUDES      ${_mpi_includes}
                       TREAT_INCLUDES_AS_SYSTEM ON
                       LIBRARIES     ${_mpi_libraries}
                       COMPILE_FLAGS ${_mpi_compile_flags}
                       LINK_FLAGS    ${_mpi_link_flags}
                       EXPORTABLE    ${BLT_EXPORT_THIRDPARTY}
                       GLOBAL        ${_blt_mpi_is_global})
endif()

add_library(blt::mpi ALIAS mpi)

unset(_blt_mpi_is_global)
unset(_blt_mpi_use_cmake_targets)
