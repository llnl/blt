# Copyright (c) Lawrence Livermore National Security, LLC and other
# BLT Project Developers. See the top-level LICENSE file for details
#
# SPDX-License-Identifier: (BSD-3-Clause)

blt_add_library(NAME               blt_pch_lib
                SOURCES            pch_lib.cpp
                HEADERS            pch_common.hpp
                PRECOMPILE_HEADERS pch_common.hpp)

# Not reused by an executable: clang rejects a -fPIC PCH in a -fPIE compile
blt_add_library(NAME           blt_pch_reuse_lib
                SOURCES        pch_reuse_lib.cpp
                REUSE_PCH_FROM blt_pch_lib)

blt_add_library(NAME        blt_unity_lib
                SOURCES     unity_a.cpp unity_b.cpp
                UNITY_BUILD ON)
