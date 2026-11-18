// Copyright (c) Lawrence Livermore National Security, LLC and other
// BLT Project Developers. See the top-level LICENSE file for details
//
// SPDX-License-Identifier: (BSD-3-Clause)

#include <omp.h>

int openmp_static_user_threads() { return omp_get_max_threads(); }
