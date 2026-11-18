# Copyright (c) Lawrence Livermore National Security, LLC and other
# BLT Project Developers. See the top-level LICENSE file for details
# 
# SPDX-License-Identifier: (BSD-3-Clause)

############################
# Setup compiler options
############################

#####################################################
# Set some variables to simplify determining compiler
# Compiler string list from:
#   https://cmake.org/cmake/help/latest/variable/CMAKE_LANG_COMPILER_ID.html
####################################################3

# Use CMake variable CMAKE_CXX_COMPILER_FRONTEND_VARIANT with CMAKE_CXX_COMPILER_ID as a 
# fallback to identify msvc style compilers.
# Use CMAKE_CXX_COMPILER_ID for all other cases.
# Some build tools (such as Ninja) are available for both Windows and non-Windows platforms,
# but we can also use native Windows build tools to detect a Visual Studio environment
# in case CMake fails to detect and set MSVC=1 for some reason.

#Determine C/C++ compiler family. 
#Start with MSVC
if("${CMAKE_CXX_COMPILER_FRONTEND_VARIANT}" STREQUAL "MSVC" 
    OR "${CMAKE_CXX_COMPILER_ID}" STREQUAL "MSVC")
    set(COMPILER_FAMILY_IS_MSVC 1)
    if(CMAKE_CXX_COMPILER_ID MATCHES "Intel" OR CMAKE_GENERATOR_TOOLSET MATCHES "Intel")
        set(COMPILER_FAMILY_IS_MSVC_INTEL 1)
    endif()

elseif("${CMAKE_CXX_COMPILER_ID}" STREQUAL "GNU")
    set(C_COMPILER_FAMILY_IS_GNU 1)
    message(STATUS "C Compiler family is GNU")

elseif("${CMAKE_CXX_COMPILER_ID}" MATCHES "Clang") # For Clang or AppleClang
    set(C_COMPILER_FAMILY_IS_CLANG 1)
    message(STATUS "C Compiler family is Clang")

elseif("${CMAKE_CXX_COMPILER_ID}" STREQUAL "XL")
    set(C_COMPILER_FAMILY_IS_XL 1)
    message(STATUS "C Compiler family is XL")

elseif("${CMAKE_CXX_COMPILER_ID}" STREQUAL "Intel")
    set(C_COMPILER_FAMILY_IS_INTEL 1)
    message(STATUS "C Compiler family is Intel")

elseif("${CMAKE_CXX_COMPILER_ID}" STREQUAL "IntelLLVM")
    set(C_COMPILER_FAMILY_IS_INTELLLVM 1)
    message(STATUS "C Compiler family is IntelLLVM")

elseif("${CMAKE_CXX_COMPILER_ID}" STREQUAL "PGI")
    set(C_COMPILER_FAMILY_IS_PGI 1)
    message(STATUS "C Compiler family is PGI")

elseif("${CMAKE_CXX_COMPILER_ID}" STREQUAL "Cray")
    set(C_COMPILER_FAMILY_IS_CRAY 1)
    message(STATUS "C Compiler family is Cray")

else()
    set(FAILURE_MODE_REPORT "
    C/CXX compiler family not recognized (
    CMAKE_CXX_COMPILER_ID='${CMAKE_CXX_COMPILER_ID}', 
    CMAKE_CXX_COMPILER_FRONTEND_VARIANT='${CMAKE_CXX_COMPILER_FRONTEND_VARIANT}'
    )
    ")
    message(STATUS ${FAILURE_MODE_REPORT})
endif()

# Determine Fortran compiler family 
if("${CMAKE_Fortran_COMPILER_ID}" STREQUAL "GNU")
    set(Fortran_COMPILER_FAMILY_IS_GNU 1)
    message(STATUS "Fortran Compiler family is GNU")

elseif("${CMAKE_Fortran_COMPILER_ID}" MATCHES "Clang") # For Clang or AppleClang
    set(Fortran_COMPILER_FAMILY_IS_CLANG 1)
    message(STATUS "Fortran Compiler family is Clang")

elseif("${CMAKE_Fortran_COMPILER_ID}" MATCHES "Flang") # For Flang compilers
    set(Fortran_COMPILER_FAMILY_IS_CLANG 1 CACHE BOOL "")
    message(STATUS "Fortran Compiler family is Clang")

elseif("${CMAKE_Fortran_COMPILER_ID}" STREQUAL "XL")
    set(Fortran_COMPILER_FAMILY_IS_XL 1)
    message(STATUS "Fortran Compiler family is XL")

elseif("${CMAKE_Fortran_COMPILER_ID}" STREQUAL "Intel")
    set(Fortran_COMPILER_FAMILY_IS_INTEL 1)
    message(STATUS "Fortran Compiler family is Intel")

elseif("${CMAKE_Fortran_COMPILER_ID}" STREQUAL "IntelLLVM")
    set(Fortran_COMPILER_FAMILY_IS_INTELLLVM 1)
    message(STATUS "Fortran Compiler family is IntelLLVM")

elseif("${CMAKE_Fortran_COMPILER_ID}" STREQUAL "PGI")
    set(Fortran_COMPILER_FAMILY_IS_PGI 1)
    message(STATUS "Fortran Compiler family is PGI")

elseif("${CMAKE_Fortran_COMPILER_ID}" STREQUAL "Cray")
    set(Fortran_COMPILER_FAMILY_IS_CRAY 1)
    message(STATUS "Fortran Compiler family is Cray")

elseif(ENABLE_FORTRAN)
    message(STATUS "Fortran Compiler family not set!!!")
endif()


#################################################################################
# PGI doesn't support a SYSTEM flag for include directories. Since this is CMake's
# default for imported targets, we need to disable this feature for PGI.
#################################################################################
if(${C_COMPILER_FAMILY_IS_PGI})
    set(CMAKE_NO_SYSTEM_FROM_IMPORTED TRUE)
endif()

################################################
# Support for extra compiler flags and defines
################################################

message(STATUS "Adding optional BLT definitions and compiler flags")

####################################################
# create relocatable static libs by default
####################################################
if(NOT DEFINED CMAKE_POSITION_INDEPENDENT_CODE)
    set(CMAKE_POSITION_INDEPENDENT_CODE TRUE)
endif()

##############################################
# Support extra definitions for all targets
##############################################
if(BLT_DEFINES)
    add_definitions(${BLT_DEFINES})
    message(STATUS "Added \"${BLT_DEFINES}\" to definitions")
endif()

##########################################
# If set, BLT_<LANG>_FLAGS are added to 
# all targets that use <LANG>-Compiler
##########################################

if(BLT_C_FLAGS)
    set(CMAKE_C_FLAGS "${CMAKE_C_FLAGS} ${BLT_C_FLAGS}")
    message(STATUS "Updated CMAKE_C_FLAGS to \"${CMAKE_C_FLAGS}\"")
endif()

if(BLT_CXX_FLAGS)
    set(CMAKE_CXX_FLAGS "${CMAKE_CXX_FLAGS} ${BLT_CXX_FLAGS}")
    message(STATUS "Updated CMAKE_CXX_FLAGS to \"${CMAKE_CXX_FLAGS}\"")
endif()

if(ENABLE_FORTRAN AND BLT_FORTRAN_FLAGS)
    set(CMAKE_Fortran_FLAGS "${CMAKE_Fortran_FLAGS} ${BLT_FORTRAN_FLAGS}")
    message(STATUS "Updated CMAKE_Fortran_FLAGS to \"${CMAKE_Fortran_FLAGS}\"")
endif()

if(ENABLE_CUDA AND BLT_CUDA_FLAGS)
    set(CMAKE_CUDA_FLAGS "${CMAKE_CUDA_FLAGS} ${BLT_CUDA_FLAGS}")
    message(STATUS "Updated CMAKE_CUDA_FLAGS to \"${CMAKE_CUDA_FLAGS}\"")
endif()

if(BLT_EXE_LINKER_FLAGS)
    set(CMAKE_EXE_LINKER_FLAGS "${CMAKE_EXE_LINKER_FLAGS} ${BLT_EXE_LINKER_FLAGS}")
    message(STATUS "Updated CMAKE_EXE_LINKER_FLAGS to \"${CMAKE_EXE_LINKER_FLAGS}\"")
endif()


###############################################################
# Support extra flags based on CMake configuration type
###############################################################
set(_blt_cfg_types DEBUG RELEASE RELWITHDEBINFO MINSIZEREL)

foreach(_blt_cfg_type IN LISTS _blt_cfg_types)
    # flags for the C compiler
    if(BLT_C_FLAGS_${_blt_cfg_type})
        set(CMAKE_C_FLAGS_${_blt_cfg_type}
            "${CMAKE_C_FLAGS_${_blt_cfg_type}} ${BLT_C_FLAGS_${_blt_cfg_type}}")
        message(STATUS "Updated CMAKE_C_FLAGS_${_blt_cfg_type} to \"${CMAKE_C_FLAGS_${_blt_cfg_type}}\"")
    endif()

    # flags for the C++ compiler
    if(BLT_CXX_FLAGS_${_blt_cfg_type})
        set(CMAKE_CXX_FLAGS_${_blt_cfg_type}
            "${CMAKE_CXX_FLAGS_${_blt_cfg_type}} ${BLT_CXX_FLAGS_${_blt_cfg_type}}")
        message(STATUS "Updated CMAKE_CXX_FLAGS_${_blt_cfg_type} to \"${CMAKE_CXX_FLAGS_${_blt_cfg_type}}\"")
    endif()

    # flags for the Fortran compiler
    if(ENABLE_FORTRAN AND BLT_FORTRAN_FLAGS_${_blt_cfg_type})
        set(CMAKE_Fortran_FLAGS_${_blt_cfg_type}
            "${CMAKE_Fortran_FLAGS_${_blt_cfg_type}} ${BLT_FORTRAN_FLAGS_${_blt_cfg_type}}")
        message(STATUS "Updated CMAKE_Fortran_FLAGS_${_blt_cfg_type} to \"${CMAKE_Fortran_FLAGS_${_blt_cfg_type}}\"")
    endif()
endforeach()

unset(_blt_cfg_types)
unset(_blt_cfg_type)



################################
# RPath Settings
################################
# Not only for BUILD_SHARED_LIBS: static builds can still have SHARED libraries
if(NOT DEFINED CMAKE_SKIP_BUILD_RPATH)
    set(CMAKE_SKIP_BUILD_RPATH FALSE)
endif()

if(NOT DEFINED CMAKE_BUILD_WITH_INSTALL_RPATH)
    set(CMAKE_BUILD_WITH_INSTALL_RPATH FALSE)
endif()

if(NOT DEFINED CMAKE_INSTALL_RPATH_USE_LINK_PATH)
    set(CMAKE_INSTALL_RPATH_USE_LINK_PATH TRUE)
endif()

if(DEFINED CMAKE_INSTALL_LIBDIR)
    set(_blt_install_libdir "${CMAKE_INSTALL_LIBDIR}")
else()
    set(_blt_install_libdir "lib")
endif()
set(_blt_install_full_libdir "${CMAKE_INSTALL_PREFIX}/${_blt_install_libdir}")

if(NOT DEFINED CMAKE_INSTALL_RPATH)
    set(CMAKE_INSTALL_RPATH)
    if(APPLE)
        list(APPEND CMAKE_INSTALL_RPATH "@loader_path/../${_blt_install_libdir}")
    elseif(UNIX)
        list(APPEND CMAKE_INSTALL_RPATH "$ORIGIN/../${_blt_install_libdir}")
    endif()
    if(NOT "${_blt_install_full_libdir}" IN_LIST CMAKE_PLATFORM_IMPLICIT_LINK_DIRECTORIES)
        list(APPEND CMAKE_INSTALL_RPATH "${_blt_install_full_libdir}")
    endif()
endif()

if(NOT DEFINED CMAKE_INSTALL_NAME_DIR)
    set(CMAKE_INSTALL_NAME_DIR "${_blt_install_full_libdir}")
endif()

unset(_blt_install_libdir)
unset(_blt_install_full_libdir)


##################################################################
# Additional compiler warnings and treatment of warnings as errors
##################################################################

blt_append_custom_compiler_flag(
   FLAGS_VAR BLT_ENABLE_ALL_WARNINGS_C_FLAG
     DEFAULT    "-Wall -Wextra"
     CLANG      "-Wall -Wextra" 
                       # Additional  possibilities for clang include: 
                       #       "-Wdocumentation -Wdeprecated -Weverything"
     PGI        "-Minform=warn"
     MSVC       "/W4"
                       # Additional  possibilities for visual studio include:
                       # "/Wall /wd4619 /wd4668 /wd4820 /wd4571 /wd4710"
     XL         " "    # qinfo=<grp> produces additional messages on XL
                       # qflag=<x>:<x> defines min severity level to produce messages on XL
                       #     where x is i info, w warning, e error, s severe; default is: 
                       # (default is  qflag=i:i)
     )

blt_append_custom_compiler_flag(
    FLAGS_VAR BLT_ENABLE_ALL_WARNINGS_CXX_FLAG
     DEFAULT    "-Wall -Wextra"
     CLANG      "-Wall -Wextra" 
                       # Additional  possibilities for clang include: 
                       #       "-Wdocumentation -Wdeprecated -Weverything"
     PGI        "-Minform=warn"
     MSVC       "/W4"
                       # Additional  possibilities for visual studio include:
                       # "/Wall /wd4619 /wd4668 /wd4820 /wd4571 /wd4710"
     XL         " "    # qinfo=<grp> produces additional messages on XL
                       # qflag=<x>:<x> defines min severity level to produce messages on XL
                       #     where x is i info, w warning, e error, s severe; default is: 
                       # (default is  qflag=i:i)
     )

blt_append_custom_compiler_flag(
    FLAGS_VAR BLT_WARNINGS_AS_ERRORS_CXX_FLAG
     DEFAULT  "-Werror"
     MSVC     "/WX"
     XL       "-qhalt=w"
     )

blt_append_custom_compiler_flag(
    FLAGS_VAR BLT_WARNINGS_AS_ERRORS_C_FLAG
     DEFAULT  "-Werror"
     MSVC     "/WX"
     PGI      " "
     XL       "-qhalt=w"
     )

#
# Use one MSVC runtime (/MT or /MD) for static builds; mixing them fails to link.
# With CMP0091 NEW, /MD is no longer in CMAKE_<LANG>_FLAGS*, so replacing it
# does nothing and CMAKE_MSVC_RUNTIME_LIBRARY is used instead.
#

if ( COMPILER_FAMILY_IS_MSVC AND NOT BUILD_SHARED_LIBS )
  set(_blt_cmp0091 OLD)
  if(POLICY CMP0091)
    cmake_policy(GET CMP0091 _blt_cmp0091)
  endif()
  # CMP0091 only takes effect if it was NEW when the language was first enabled
  # (e.g. a superbuild's project() with an older cmake_minimum_required)
  foreach(_lang C CXX)
    foreach(_build FLAGS FLAGS_DEBUG FLAGS_RELEASE FLAGS_MINSIZEREL FLAGS_RELWITHDEBINFO)
      if("${CMAKE_${_lang}_${_build}}" MATCHES "[/-]MDd?( |$)")
        set(_blt_cmp0091 OLD)
      endif()
    endforeach()
  endforeach()

  if ( "${_blt_cmp0091}" STREQUAL "NEW" )
    if ( BLT_ENABLE_MSVC_STATIC_MD_TO_MT AND NOT DEFINED CMAKE_MSVC_RUNTIME_LIBRARY )
      set(CMAKE_MSVC_RUNTIME_LIBRARY "MultiThreaded$<$<CONFIG:Debug>:Debug>")
      message(STATUS "Set CMAKE_MSVC_RUNTIME_LIBRARY to \"${CMAKE_MSVC_RUNTIME_LIBRARY}\"")
    endif()
  elseif ( BLT_ENABLE_MSVC_STATIC_MD_TO_MT )
    foreach(_lang C CXX)
      foreach(_build
              FLAGS FLAGS_DEBUG FLAGS_RELEASE
              FLAGS_MINSIZEREL FLAGS_RELWITHDEBINFO)
          set(_flag CMAKE_${_lang}_${_build})
          if(${_flag} MATCHES "/MD")
              string(REGEX REPLACE "/MD" "/MT" ${_flag} "${${_flag}}")
          endif()
      endforeach()
    endforeach()
  elseif (ENABLE_GTEST)
    message(FATAL_ERROR
      "For static linking with MS Visual Studio using GTEST, you must set BLT_ENABLE_MSVC_STATIC_MD_TO_MT to ON in order to enable changing /MD to /MT.")
  endif()
  unset(_blt_cmp0091)
endif()

set(langFlags "CMAKE_C_FLAGS" "CMAKE_CXX_FLAGS")

if (ENABLE_ALL_WARNINGS)
    message(STATUS  "Enabling all compiler warnings on all targets.")

    set (CMAKE_CXX_FLAGS "${BLT_ENABLE_ALL_WARNINGS_CXX_FLAG} ${CMAKE_CXX_FLAGS}")
    set (CMAKE_C_FLAGS "${BLT_ENABLE_ALL_WARNINGS_C_FLAG} ${CMAKE_C_FLAGS}")
endif()

if (ENABLE_WARNINGS_AS_ERRORS)
    message(STATUS  "Enabling treatment of warnings as errors on all targets.")

    set (CMAKE_CXX_FLAGS "${CMAKE_CXX_FLAGS} ${BLT_WARNINGS_AS_ERRORS_CXX_FLAG}")
    set (CMAKE_C_FLAGS "${CMAKE_C_FLAGS} ${BLT_WARNINGS_AS_ERRORS_C_FLAG}")
endif()

################################
# Enable Fortran
################################
if(ENABLE_FORTRAN)
    # if enabled but no fortran compiler, halt the configure
    if(CMAKE_Fortran_COMPILER)
        message(STATUS  "Fortran support enabled.")
    else()
        message(FATAL_ERROR "Fortran support selected, but no Fortran compiler was found.")
    endif()

    list(APPEND langFlags "CMAKE_Fortran_FLAGS")
else()
    message(STATUS  "Fortran support disabled.")
endif()

###################################
# Output compiler and linker flags 
###################################
foreach(flagVar ${langFlags}  "CMAKE_EXE_LINKER_FLAGS" )
    message(STATUS "${flagVar} flags are:  ${${flagVar}}")
endforeach()

##################################
# Remove implicit link directories
##################################
message(STATUS "CMake's C implicit link directories: ${CMAKE_C_IMPLICIT_LINK_DIRECTORIES}")
message(STATUS "CMake's CXX implicit link directories: ${CMAKE_CXX_IMPLICIT_LINK_DIRECTORIES}")
if (ENABLE_FORTRAN)
    message(STATUS "CMake's Fortran implicit link directories: ${CMAKE_Fortran_IMPLICIT_LINK_DIRECTORIES}")
endif ()
if (ENABLE_CUDA)
    message(STATUS "CMake's CUDA implicit link directories: ${CMAKE_CUDA_IMPLICIT_LINK_DIRECTORIES}")
endif ()

if(BLT_CMAKE_IMPLICIT_LINK_DIRECTORIES_EXCLUDE)
    message(STATUS "Removing implicit link directories: ${BLT_CMAKE_IMPLICIT_LINK_DIRECTORIES_EXCLUDE}")

    list(REMOVE_ITEM CMAKE_C_IMPLICIT_LINK_DIRECTORIES ${BLT_CMAKE_IMPLICIT_LINK_DIRECTORIES_EXCLUDE})
    message(STATUS "Updated C implicit link directories: ${CMAKE_C_IMPLICIT_LINK_DIRECTORIES}")
    list(REMOVE_ITEM CMAKE_CXX_IMPLICIT_LINK_DIRECTORIES ${BLT_CMAKE_IMPLICIT_LINK_DIRECTORIES_EXCLUDE})
    message(STATUS "Updated CXX implicit link directories: ${CMAKE_CXX_IMPLICIT_LINK_DIRECTORIES}")
    if (ENABLE_FORTRAN)
        list(REMOVE_ITEM CMAKE_Fortran_IMPLICIT_LINK_DIRECTORIES ${BLT_CMAKE_IMPLICIT_LINK_DIRECTORIES_EXCLUDE})
        message(STATUS "Updated Fortran implicit link directories: ${CMAKE_Fortran_IMPLICIT_LINK_DIRECTORIES}")
    endif ()
    if (ENABLE_CUDA)
        list(REMOVE_ITEM CMAKE_CUDA_IMPLICIT_LINK_DIRECTORIES ${BLT_CMAKE_IMPLICIT_LINK_DIRECTORIES_EXCLUDE})
        message(STATUS "Updated CUDA implicit link directories: ${CMAKE_CUDA_IMPLICIT_LINK_DIRECTORIES}")
    endif ()
endif()

##################################
# Remove implicit link libraries
##################################
message(STATUS "CMake's C implicit link libraries: ${CMAKE_C_IMPLICIT_LINK_LIBRARIES}")
message(STATUS "CMake's CXX implicit link libraries: ${CMAKE_CXX_IMPLICIT_LINK_LIBRARIES}")
if (ENABLE_FORTRAN)
    message(STATUS "CMake's Fortran implicit link libraries: ${CMAKE_Fortran_IMPLICIT_LINK_LIBRARIES}")
endif ()
if (ENABLE_CUDA)
    message(STATUS "CMake's CUDA implicit link libraries: ${CMAKE_CUDA_IMPLICIT_LINK_LIBRARIES}")
endif ()

if(BLT_CMAKE_IMPLICIT_LINK_LIBRARIES_EXCLUDE)
    message(STATUS "Removing implicit link libraries: ${BLT_CMAKE_IMPLICIT_LINK_LIBRARIES_EXCLUDE}")

    list(REMOVE_ITEM CMAKE_C_IMPLICIT_LINK_LIBRARIES ${BLT_CMAKE_IMPLICIT_LINK_LIBRARIES_EXCLUDE})
    message(STATUS "Updated C implicit link libraries: ${CMAKE_C_IMPLICIT_LINK_LIBRARIES}")
    list(REMOVE_ITEM CMAKE_CXX_IMPLICIT_LINK_LIBRARIES ${BLT_CMAKE_IMPLICIT_LINK_LIBRARIES_EXCLUDE})
    message(STATUS "Updated CXX implicit link libraries: ${CMAKE_CXX_IMPLICIT_LINK_LIBRARIES}")
    if (ENABLE_FORTRAN)
        list(REMOVE_ITEM CMAKE_Fortran_IMPLICIT_LINK_LIBRARIES ${BLT_CMAKE_IMPLICIT_LINK_LIBRARIES_EXCLUDE})
        message(STATUS "Updated Fortran implicit link libraries: ${CMAKE_Fortran_IMPLICIT_LINK_LIBRARIES}")
    endif ()
    if (ENABLE_CUDA)
        list(REMOVE_ITEM CMAKE_CUDA_IMPLICIT_LINK_LIBRARIES ${BLT_CMAKE_IMPLICIT_LINK_LIBRARIES_EXCLUDE})
        message(STATUS "Updated CUDA implicit link libraries: ${CMAKE_CUDA_IMPLICIT_LINK_LIBRARIES}")
    endif ()
endif()
