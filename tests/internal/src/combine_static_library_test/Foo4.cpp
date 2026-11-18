// Copyright (c) Lawrence Livermore National Security, LLC and other
// BLT Project Developers. See the top-level LICENSE file for details
//
// SPDX-License-Identifier: (BSD-3-Clause)

#include "Foo1.hpp"

bool foo4_uses_foo1() { return blt_test::Foo1().output() == "I am Foo #1"; }
