# Copyright (c) Lawrence Livermore National Security, LLC and other
# BLT Project Developers. See the top-level LICENSE file for details
#
# SPDX-License-Identifier: (BSD-3-Clause)

# cmake -DBLT_BENCHMARK_COMMAND=<command;args...> -P BLTRunBenchmark.cmake

if(NOT "$ENV{BLT_RUN_BENCHMARKS}")
    message("BLT benchmark skipped: build the run_benchmarks target or set BLT_RUN_BENCHMARKS=1 to run it")
    return()
endif()

if(NOT BLT_BENCHMARK_COMMAND)
    message(FATAL_ERROR "BLTRunBenchmark.cmake: BLT_BENCHMARK_COMMAND is not set")
endif()

execute_process(COMMAND ${BLT_BENCHMARK_COMMAND} RESULT_VARIABLE _result)
if(NOT _result EQUAL 0)
    message(FATAL_ERROR "Benchmark failed: ${_result}")
endif()
