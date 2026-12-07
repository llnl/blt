# Copyright (c) Lawrence Livermore National Security, LLC and other
# BLT Project Developers. See the top-level LICENSE file for details
#
# SPDX-License-Identifier: (BSD-3-Clause)

# Like a prebuilt TPL static library: reached through an imported library, so
# it lands after the OpenMP runtime on the link line
blt_add_library(NAME       openmp_static_user
                SOURCES    openmp_static_user.cpp
                SHARED     FALSE)
blt_add_target_compile_flags(TO openmp_static_user FLAGS ${OpenMP_CXX_FLAGS})

blt_import_library(NAME      openmp_static_user_tpl
                   LIBRARIES openmp_static_user)

blt_add_executable(NAME       openmp_link_order_smoke
                   SOURCES    openmp_link_order_smoke.cpp
                   DEPENDS_ON blt::openmp openmp_static_user_tpl)
blt_add_test(NAME    openmp_link_order_smoke
             COMMAND openmp_link_order_smoke)
