// Copyright (c) Lawrence Livermore National Security, LLC and other
// BLT Project Developers. See the top-level LICENSE file for details
//
// SPDX-License-Identifier: (BSD-3-Clause)

int openmp_static_user_threads();

int main() { return openmp_static_user_threads() > 0 ? 0 : 1; }
