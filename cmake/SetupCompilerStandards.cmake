# Copyright (c) Lawrence Livermore National Security, LLC and other
# BLT Project Developers. See the top-level LICENSE file for details
# 
# SPDX-License-Identifier: (BSD-3-Clause)

if(NOT DEFINED CMAKE_CXX_EXTENSIONS)
    message(STATUS "Setting CMAKE_CXX_EXTENSIONS to OFF")
    set(CMAKE_CXX_EXTENSIONS OFF)
endif()
set(CMAKE_CXX_STANDARD_REQUIRED ON)

macro(_blt_append_std_flag_fallback _blt_std)
    if(NOT CMAKE_CXX${_blt_std}_STANDARD_COMPILE_OPTION)
        blt_append_custom_compiler_flag(${ARGN})
    endif()
endmacro()

set(BLT_CXX_STD "" CACHE STRING "Version of C++ standard")
set_property(CACHE BLT_CXX_STD PROPERTY STRINGS c++98 c++11 c++14 c++17 c++20 c++23)

if (BLT_CXX_STD)
    if( BLT_CXX_STD STREQUAL c++98 ) 
        set(CMAKE_CXX_STANDARD 98)
    elseif( BLT_CXX_STD STREQUAL c++11 )
        set(CMAKE_CXX_STANDARD 11)
        _blt_append_std_flag_fallback(11
            FLAGS_VAR CMAKE_CXX_FLAGS
            DEFAULT " "
            XL "-std=c++11"
            PGI "--c++11")
    elseif( BLT_CXX_STD STREQUAL c++14)
        set(CMAKE_CXX_STANDARD 14)
        _blt_append_std_flag_fallback(14
            FLAGS_VAR CMAKE_CXX_FLAGS
            DEFAULT " "
            XL "-std=c++14"
            PGI "--c++14")
    elseif( BLT_CXX_STD STREQUAL c++17)
        # Error out on what does not support C++17
        if("${CMAKE_CXX_COMPILER_ID}" STREQUAL "XL")
            message(FATAL_ERROR "XL does not support C++17.")
        endif()
        set(CMAKE_CXX_STANDARD 17)
        _blt_append_std_flag_fallback(17
            FLAGS_VAR CMAKE_CXX_FLAGS
            DEFAULT " "
            PGI "--c++17")
    elseif( BLT_CXX_STD STREQUAL c++20)
        # Error out on what does not support C++20
        if("${CMAKE_CXX_COMPILER_ID}" STREQUAL "XL")
            message(FATAL_ERROR "XL does not support C++20.")
        endif()
        if("${CMAKE_CXX_COMPILER_ID}" STREQUAL "PGI")
            message(FATAL_ERROR "PGI does not support C++20.")
        endif()
        set(CMAKE_CXX_STANDARD 20)
    elseif( BLT_CXX_STD STREQUAL c++23)
        # Error out on what does not support C++23
        if("${CMAKE_CXX_COMPILER_ID}" STREQUAL "XL")
            message(FATAL_ERROR "XL does not support C++23.")
        endif()
        if("${CMAKE_CXX_COMPILER_ID}" STREQUAL "PGI")
            message(FATAL_ERROR "PGI does not support C++23.")
        endif()
        set(CMAKE_CXX_STANDARD 23)
    else()
        message(FATAL_ERROR "${BLT_CXX_STD} is an invalid entry for BLT_CXX_STD. "
                            "Valid Options are ( c++98, c++11, c++14, c++17, c++20, c++23 )")
    endif()

    message(STATUS "Standard C++${CMAKE_CXX_STANDARD} selected")

    if (ENABLE_CUDA)
       if (NOT DEFINED CMAKE_CUDA_STANDARD)
          set(CMAKE_CUDA_STANDARD ${CMAKE_CXX_STANDARD})
       endif()

       message(STATUS "Standard C++${CMAKE_CUDA_STANDARD} selected for CUDA")
    endif()

    if (ENABLE_HIP AND ${CMAKE_VERSION} VERSION_GREATER_EQUAL "3.21.0")
       if (NOT DEFINED CMAKE_HIP_STANDARD)
          set(CMAKE_HIP_STANDARD ${CMAKE_CXX_STANDARD})
       endif()

       message(STATUS "Standard C++${CMAKE_HIP_STANDARD} selected for HIP")
    endif()
endif()
