// Copyright (c) Lawrence Livermore National Security, LLC and other
// BLT Project Developers. See the top-level LICENSE file for details
//
// SPDX-License-Identifier: (BSD-3-Clause)

bool foo4_uses_foo1();

int main() { return foo4_uses_foo1() ? 0 : 1; }
