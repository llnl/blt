# Copyright (c) Lawrence Livermore National Security, LLC and other
# BLT Project Developers. See the top-level LICENSE file for details
#
# SPDX-License-Identifier: (BSD-3-Clause)

#################################################
# OpenMP
# (OpenMP support is provided by the compiler)
#################################################

find_package(OpenMP REQUIRED)

# check if the openmp flags used for C/C++ are different from the openmp flags
# used by the Fortran compiler
set(_flags_differ FALSE)
if(BLT_ENABLE_FORTRAN)
    string(COMPARE NOTEQUAL "${OpenMP_CXX_FLAGS}" "${OpenMP_Fortran_FLAGS}"
           _flags_differ)
endif()
set(BLT_OPENMP_FLAGS_DIFFER ${_flags_differ} CACHE BOOL "")

set(_cuda_host_flag_prefix "")
if(BLT_ENABLE_CUDA AND "${CMAKE_CUDA_COMPILER}" MATCHES "nvcc")
    set(_cuda_host_flag_prefix "-Xcompiler=")
endif()

# An ALIAS of a non-global imported target requires CMake 3.18
set(_blt_openmp_is_global OFF)
if(NOT BLT_EXPORT_THIRDPARTY AND CMAKE_VERSION VERSION_LESS "3.18.0")
    set(_blt_openmp_is_global ON)
endif()

# When the C/C++ and Fortran OpenMP flags differ (e.g. clang with gfortran) keep
# the hand-built flags: they select link flags by link language, CMake's do not.
set(_blt_openmp_use_cmake_targets FALSE)
if(NOT BLT_OPENMP_COMPILE_FLAGS AND NOT BLT_OPENMP_LINK_FLAGS AND NOT BLT_OPENMP_FLAGS_DIFFER)
    set(_blt_openmp_use_cmake_targets TRUE)
endif()

if(_blt_openmp_use_cmake_targets)
    blt_import_library(NAME          openmp
                       EXPORTABLE    ${BLT_EXPORT_THIRDPARTY}
                       GLOBAL        ${_blt_openmp_is_global})

    set(_blt_openmp_targets)
    foreach(_lang C CXX Fortran)
        if(TARGET OpenMP::OpenMP_${_lang})
            list(APPEND _blt_openmp_targets OpenMP::OpenMP_${_lang})
        endif()
    endforeach()

    foreach(_tgt IN LISTS _blt_openmp_targets)
        _blt_copy_usage_requirements(TO openmp FROM ${_tgt})
    endforeach()

    # CMake's targets only cover C, CXX and Fortran sources
    set(_blt_openmp_extra_compile_flags)
    if(BLT_ENABLE_CUDA)
        list(APPEND _blt_openmp_extra_compile_flags
             "$<$<COMPILE_LANGUAGE:CUDA>:SHELL:${_cuda_host_flag_prefix}${OpenMP_CXX_FLAGS}>")
    endif()
    if(BLT_ENABLE_HIP)
        list(APPEND _blt_openmp_extra_compile_flags
             "$<$<COMPILE_LANGUAGE:HIP>:SHELL:${OpenMP_CXX_FLAGS}>")
    endif()
    if(_blt_openmp_extra_compile_flags AND NOT COMPILER_FAMILY_IS_MSVC)
        blt_add_target_compile_flags(TO openmp FLAGS ${_blt_openmp_extra_compile_flags})
    endif()

    # The driver then adds the runtime after all libraries. FindOpenMP's runtime
    # library can land before a static library that needs it (--as-needed).
    if(NOT COMPILER_FAMILY_IS_MSVC)
        blt_add_target_link_flags(TO openmp FLAGS ${OpenMP_CXX_FLAGS})
    endif()

    message(STATUS "BLT OpenMP target uses: ${_blt_openmp_targets}")
    if(_blt_openmp_extra_compile_flags)
        message(STATUS "BLT OpenMP extra flags: ${_blt_openmp_extra_compile_flags}")
    endif()
    unset(_blt_openmp_targets)
    unset(_blt_openmp_extra_compile_flags)
else()
    set(_compile_flags)
    set(_link_flags)

    if(NOT COMPILER_FAMILY_IS_MSVC AND BLT_ENABLE_CUDA AND BLT_OPENMP_FLAGS_DIFFER)
        set(_compile_flags
            "$<$<AND:$<NOT:$<COMPILE_LANGUAGE:CUDA>>,$<NOT:$<COMPILE_LANGUAGE:Fortran>>>:SHELL:${OpenMP_CXX_FLAGS}>"
            "$<$<COMPILE_LANGUAGE:CUDA>:SHELL:${_cuda_host_flag_prefix}${OpenMP_CXX_FLAGS}>"
            "$<$<COMPILE_LANGUAGE:Fortran>:SHELL:${OpenMP_Fortran_FLAGS}>")
    elseif(NOT COMPILER_FAMILY_IS_MSVC AND BLT_ENABLE_CUDA)
        set(_compile_flags
            "$<$<NOT:$<COMPILE_LANGUAGE:CUDA>>:SHELL:${OpenMP_CXX_FLAGS}>"
            "$<$<COMPILE_LANGUAGE:CUDA>:SHELL:${_cuda_host_flag_prefix}${OpenMP_CXX_FLAGS}>")
    elseif(NOT COMPILER_FAMILY_IS_MSVC AND BLT_OPENMP_FLAGS_DIFFER)
        set(_compile_flags
            "$<$<NOT:$<COMPILE_LANGUAGE:Fortran>>:SHELL:${OpenMP_CXX_FLAGS}>"
            "$<$<COMPILE_LANGUAGE:Fortran>:SHELL:${OpenMP_Fortran_FLAGS}>")
    else()
        set(_compile_flags "SHELL:${OpenMP_CXX_FLAGS}")
    endif()

    if(NOT COMPILER_FAMILY_IS_MSVC)
        if( ${CMAKE_VERSION} VERSION_GREATER_EQUAL "3.18.0" )
            set(_link_exp LINK_LANGUAGE)
        else()
            set(_link_exp COMPILE_LANGUAGE)
        endif()

        if(BLT_OPENMP_FLAGS_DIFFER)
            set(_link_flags
                $<$<NOT:$<${_link_exp}:Fortran>>:${OpenMP_CXX_FLAGS}>
                $<$<${_link_exp}:Fortran>:${OpenMP_Fortran_FLAGS}>)
        else()
            set(_link_flags ${OpenMP_CXX_FLAGS})
        endif()
    endif()

    # Allow user to override
    if (BLT_OPENMP_COMPILE_FLAGS)
        set(_compile_flags ${BLT_OPENMP_COMPILE_FLAGS})
    endif()
    if (BLT_OPENMP_LINK_FLAGS)
        set(_link_flags ${BLT_OPENMP_LINK_FLAGS})
    endif()

    message(STATUS "BLT OpenMP Compile Flags: ${_compile_flags}")
    message(STATUS "BLT OpenMP Link Flags:    ${_link_flags}")

    blt_import_library(NAME          openmp
                       COMPILE_FLAGS ${_compile_flags}
                       LINK_FLAGS    ${_link_flags}
                       EXPORTABLE    ${BLT_EXPORT_THIRDPARTY}
                       GLOBAL        ${_blt_openmp_is_global})
endif()

add_library(blt::openmp ALIAS openmp)

unset(_blt_openmp_is_global)
unset(_blt_openmp_use_cmake_targets)
