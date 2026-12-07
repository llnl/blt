// Copyright (c) Lawrence Livermore National Security, LLC and other
// BLT Project Developers. See the top-level LICENSE file for details
//
// SPDX-License-Identifier: (BSD-3-Clause)

#if defined(BLT_TEST_OBJECT_OPENMP) && !defined(_OPENMP)
  #error "OBJECT library depending on blt::openmp was compiled without OpenMP"
#endif

#if defined(BLT_TEST_OBJECT_MPI)
  #include <mpi.h>
#endif

int tpl_object_value() { return 0; }
