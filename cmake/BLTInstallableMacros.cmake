# Copyright (c) Lawrence Livermore National Security, LLC and other
# BLT Project Developers. See the top-level LICENSE file for details
# 
# SPDX-License-Identifier: (BSD-3-Clause)

# Macros used to create targets for third-party libraries in downstream targets.

##------------------------------------------------------------------------------
## blt_assert_exists( [DIRECTORIES [<dir1> <dir2> ...] ]
##                    [TARGETS [<target1> <target2> ...] ]
##                    [FILES <file1> <file2> ...] )
##
## Throws a FATAL_ERROR message if any of the specified directories, files, or 
## targets do not exist.
##------------------------------------------------------------------------------
function(blt_assert_exists)

    set(options)
    set(singleValueArgs)
    set(multiValueArgs DIRECTORIES TARGETS FILES)

    # parse macro arguments
    cmake_parse_arguments(arg
        "${options}" "${singleValueArgs}" "${multiValueArgs}" ${ARGN} )

    if (DEFINED arg_DIRECTORIES)
        foreach (_dir ${arg_DIRECTORIES})
            if (NOT IS_DIRECTORY ${_dir})
                message(FATAL_ERROR "directory [${_dir}] does not exist!")
            endif()
        endforeach()
    endif()

    if (DEFINED arg_FILES)
        foreach (_file ${arg_FILES})
            if (NOT EXISTS ${_file})
                message(FATAL_ERROR "file [${_file}] does not exist!")
            endif()
        endforeach()
    endif()

    if (DEFINED arg_TARGETS)
        foreach (_target ${arg_TARGETS})
            if (NOT TARGET ${_target})
                message(FATAL_ERROR "target [${_target}] does not exist!")
            endif()
        endforeach()
    endif()

endfunction(blt_assert_exists)


##------------------------------------------------------------------------------
## _blt_return_outputs(<variable name> ...)
##
## A macro so that PARENT_SCOPE refers to the caller of the invoking function.
##------------------------------------------------------------------------------
macro(_blt_return_outputs)
    foreach(_blt_return_var ${ARGN})
        if(DEFINED ${_blt_return_var})
            set(${_blt_return_var} "${${_blt_return_var}}" PARENT_SCOPE)
        else()
            unset(${_blt_return_var} PARENT_SCOPE)
        endif()
    endforeach()
    unset(_blt_return_var)
endmacro(_blt_return_outputs)


##------------------------------------------------------------------------------
## _blt_copy_usage_requirements(TO <target> FROM <target>
##                              [COMPILE_LANGUAGE <lang>])
##
## Copies rather than links: object libraries only inherit usage requirements
## set directly on their dependencies, and exports must not refer to FROM.
## Include directories are never scoped: downstream configs (e.g. axom's) drop
## include directories that are not existing paths.
##------------------------------------------------------------------------------
function(_blt_copy_usage_requirements)
    cmake_parse_arguments(arg "" "TO;FROM;COMPILE_LANGUAGE" "" ${ARGN})

    foreach(_prop INCLUDE_DIRECTORIES COMPILE_DEFINITIONS COMPILE_OPTIONS
                  LINK_OPTIONS LINK_DIRECTORIES LINK_LIBRARIES)
        get_target_property(_values ${arg_FROM} INTERFACE_${_prop})
        if(NOT _values)
            continue()
        endif()

        # e.g. FindOpenMP's include directories; would vanish from an export
        string(REGEX REPLACE "\\$<BUILD_INTERFACE:([^<>]*)>" "\\1" _values "${_values}")

        if(arg_COMPILE_LANGUAGE AND "${_prop}" MATCHES "^(COMPILE_OPTIONS|COMPILE_DEFINITIONS)$")
            set(_scoped)
            foreach(_value IN LISTS _values)
                list(APPEND _scoped "$<$<COMPILE_LANGUAGE:${arg_COMPILE_LANGUAGE}>:${_value}>")
            endforeach()
            set(_values ${_scoped})
        endif()

        get_target_property(_existing ${arg_TO} INTERFACE_${_prop})
        if(_existing)
            list(REMOVE_DUPLICATES _values)
            foreach(_value IN LISTS _existing)
                list(REMOVE_ITEM _values "${_value}")
            endforeach()
        endif()
        if(NOT _values)
            continue()
        endif()

        if("${_prop}" STREQUAL "INCLUDE_DIRECTORIES" AND NOT CMAKE_NO_SYSTEM_FROM_IMPORTED)
            set_property(TARGET ${arg_TO} APPEND PROPERTY
                         INTERFACE_SYSTEM_INCLUDE_DIRECTORIES ${_values})
        endif()
        set_property(TARGET ${arg_TO} APPEND PROPERTY INTERFACE_${_prop} ${_values})
    endforeach()
endfunction(_blt_copy_usage_requirements)

##------------------------------------------------------------------------------
## _blt_target_usage(<target> <scope> <INCLUDE_DIRECTORIES|COMPILE_DEFINITIONS|
##                                     COMPILE_OPTIONS|LINK_OPTIONS> [values...])
##
## CMake 3.15 rejects target_*() commands on imported UNKNOWN libraries, so
## there the INTERFACE_* property is appended directly.
##------------------------------------------------------------------------------
function(_blt_target_usage target scope kind)
    set(_values ${ARGN})
    if("${_values}" STREQUAL "")
        return()
    endif()

    get_target_property(_imported ${target} IMPORTED)
    get_target_property(_type ${target} TYPE)
    if(_imported AND "${_type}" STREQUAL "UNKNOWN_LIBRARY" AND CMAKE_VERSION VERSION_LESS "3.16.0")
        if("${kind}" STREQUAL "INCLUDE_DIRECTORIES")
            # target_include_directories makes relative paths absolute
            set(_abs_values)
            foreach(_value IN LISTS _values)
                if(NOT "${_value}" MATCHES "^\\$<" AND NOT IS_ABSOLUTE "${_value}")
                    set(_value "${CMAKE_CURRENT_SOURCE_DIR}/${_value}")
                endif()
                list(APPEND _abs_values "${_value}")
            endforeach()
            set(_values ${_abs_values})
        elseif("${kind}" STREQUAL "COMPILE_DEFINITIONS")
            # target_compile_definitions removes a leading -D
            list(TRANSFORM _values REPLACE "^-D" "")
        endif()
        set_property(TARGET ${target} APPEND PROPERTY INTERFACE_${kind} ${_values})
    elseif("${kind}" STREQUAL "INCLUDE_DIRECTORIES")
        target_include_directories(${target} ${scope} ${_values})
    elseif("${kind}" STREQUAL "COMPILE_DEFINITIONS")
        target_compile_definitions(${target} ${scope} ${_values})
    elseif("${kind}" STREQUAL "COMPILE_OPTIONS")
        target_compile_options(${target} ${scope} ${_values})
    elseif("${kind}" STREQUAL "LINK_OPTIONS")
        target_link_options(${target} ${scope} ${_values})
    else()
        message(FATAL_ERROR "_blt_target_usage: unknown usage requirement '${kind}'")
    endif()
endfunction(_blt_target_usage)


##------------------------------------------------------------------------------
## blt_inherit_target_info( TO       <target>
##                          FROM     <target>
##                          OBJECT   [TRUE|FALSE])
##
##  The purpose of this macro is if you want to grab all the inheritable info
##  from the FROM target but don't want to make the TO target depend on it.
##  Which is useful if you don't want to export the FROM target.
##
##  The OBJECT parameter is because object libraries can only inherit certain
##  properties.
##
##  This inherits the following properties:
##    INTERFACE_COMPILE_DEFINITIONS
##    INTERFACE_INCLUDE_DIRECTORIES
##    INTERFACE_LINK_DIRECTORIES
##    INTERFACE_LINK_LIBRARIES
##    INTERFACE_SYSTEM_INCLUDE_DIRECTORIES
##------------------------------------------------------------------------------
function(blt_inherit_target_info)
    set(options)
    set(singleValueArgs TO FROM OBJECT)
    set(multiValueArgs)

    # Parse the arguments
    cmake_parse_arguments(arg "${options}" "${singleValueArgs}"
                        "${multiValueArgs}" ${ARGN} )

    # Check arguments
    if ( NOT DEFINED arg_TO )
        message( FATAL_ERROR "Must provide a TO argument to the 'blt_inherit_target' macro" )
    endif()

    if ( NOT DEFINED arg_FROM )
        message( FATAL_ERROR "Must provide a FROM argument to the 'blt_inherit_target' macro" )
    endif()

    blt_determine_scope(TARGET ${arg_TO} OUT _blt_inherit_target_info_scope)

    get_target_property(_interface_system_includes
                        ${arg_FROM} INTERFACE_SYSTEM_INCLUDE_DIRECTORIES)
    if ( _interface_system_includes )
        target_include_directories(${arg_TO} SYSTEM ${_blt_inherit_target_info_scope} ${_interface_system_includes})
    endif()

    get_target_property(_interface_includes
                        ${arg_FROM} INTERFACE_INCLUDE_DIRECTORIES)
    if ( _interface_includes )
        target_include_directories(${arg_TO} ${_blt_inherit_target_info_scope} ${_interface_includes})
    endif()

    get_target_property(_interface_defines
                        ${arg_FROM} INTERFACE_COMPILE_DEFINITIONS)
    if ( _interface_defines )
        target_compile_definitions( ${arg_TO} ${_blt_inherit_target_info_scope} ${_interface_defines})
    endif()

    get_target_property(_interface_link_options
                        ${arg_FROM} INTERFACE_LINK_OPTIONS)
    if ( _interface_link_options )
        target_link_options( ${arg_TO} ${_blt_inherit_target_info_scope} ${_interface_link_options})
    endif()

    get_target_property(_interface_compile_options
                        ${arg_FROM} INTERFACE_COMPILE_OPTIONS)
    if ( _interface_compile_options )
        target_compile_options( ${arg_TO} ${_blt_inherit_target_info_scope} ${_interface_compile_options})
    endif()

    if ( NOT arg_OBJECT )
        get_target_property(_interface_link_directories
                            ${arg_FROM} INTERFACE_LINK_DIRECTORIES)
        if ( _interface_link_directories )
            target_link_directories( ${arg_TO} ${_blt_inherit_target_info_scope} ${_interface_link_directories})
        endif()

        get_target_property(_interface_link_libraries
                            ${arg_FROM} INTERFACE_LINK_LIBRARIES)
        if ( _interface_link_libraries )
            target_link_libraries( ${arg_TO} ${_blt_inherit_target_info_scope} ${_interface_link_libraries})
        endif()
    endif()

    unset(_blt_inherit_target_info_scope)

endfunction(blt_inherit_target_info)

##------------------------------------------------------------------------------
## blt_list_append( TO <list> ELEMENTS [ <element>...] IF <bool> )
##
## Appends elements to a list if the specified bool evaluates to true.
##------------------------------------------------------------------------------
function(blt_list_append)

    set(options)
    set(singleValueArgs TO IF)
    set(multiValueArgs ELEMENTS )

    # parse macro arguments
    cmake_parse_arguments(arg
        "${options}" "${singleValueArgs}" "${multiValueArgs}" ${ARGN} )

     # Sanity checks
    if( NOT DEFINED arg_TO )
        message(FATAL_ERROR "blt_list_append() requires a TO <list> argument")
    endif()

    # determine if we should add the elements to the list
    set(_shouldAdd FALSE )
    set(_listVar "${ARGN}")         # convert macro arguments to list variable
    if("IF" IN_LIST _listVar)
        set(_shouldAdd ${arg_IF})   # use IF condition, when present
    else()
        set(_shouldAdd TRUE)        # otherwise, always add the elements
    endif()

    # append if
    if ( ${_shouldAdd} )
        # check that ELEMENTS parameter is defined/non-empty before appending
        if ( NOT DEFINED arg_ELEMENTS )
            message(FATAL_ERROR "blt_list_append() requires ELEMENTS to be specified and non-empty" )
        endif()

        list( APPEND ${arg_TO} ${arg_ELEMENTS} )
    endif()

    unset(_shouldAdd)
    unset(_listVar)

    _blt_return_outputs(${arg_TO})
endfunction(blt_list_append)


##------------------------------------------------------------------------------
## blt_list_remove_duplicates( TO <list> )
##
## Removes duplicate elements from the given TO list.
##------------------------------------------------------------------------------
function(blt_list_remove_duplicates)

    set(options)
    set(singleValueArgs TO )
    set(multiValueArgs )

    # parse macro arguments
    cmake_parse_arguments(arg
        "${options}" "${singleValueArgs}" "${multiValueArgs}" ${ARGN} )

    # Sanity checks
    if( NOT DEFINED arg_TO )
        message(FATAL_ERROR "blt_list_append() requires a TO <list> argument")
    endif()

    if ( ${arg_TO} )
        list(REMOVE_DUPLICATES ${arg_TO} )
    endif()

    _blt_return_outputs(${arg_TO})
endfunction(blt_list_remove_duplicates)


##------------------------------------------------------------------------------
## blt_add_target_link_flags (TO    <target>
##                            SCOPE <PUBLIC (Default)| INTERFACE | PRIVATE>
##                            FLAGS [FOO [BAR ...]])
##
## Adds linker flags to a target by appending to the target's existing flags.
##------------------------------------------------------------------------------
function(blt_add_target_link_flags)

    set(options)
    set(singleValuedArgs TO SCOPE)
    set(multiValuedArgs FLAGS)

    ## parse the arguments to the macro
    cmake_parse_arguments(arg
         "${options}" "${singleValuedArgs}" "${multiValuedArgs}" ${ARGN} )

    # Only add the flag if it is not empty
    if(NOT "${arg_FLAGS}" STREQUAL "")
        blt_determine_scope(TARGET ${arg_TO} SCOPE "${arg_SCOPE}" OUT _blt_add_target_link_flags_scope)

        # Note: "SHELL:"" causes the flags to be not de-duplicated and parsed with
        # separate_arguments
        if(NOT "${arg_FLAGS}" MATCHES SHELL:)
            _blt_target_usage(${arg_TO} ${_blt_add_target_link_flags_scope} LINK_OPTIONS SHELL:${arg_FLAGS})
        else()
            _blt_target_usage(${arg_TO} ${_blt_add_target_link_flags_scope} LINK_OPTIONS ${arg_FLAGS})
        endif()
    endif()

    unset(_blt_add_target_link_flags_scope)

endfunction(blt_add_target_link_flags)


##-----------------------------------------------------------------------------
## blt_determine_scope(TARGET <target>
##                     SCOPE  <PUBLIC (Default)| INTERFACE | PRIVATE>
##                     OUT    <out variable name>)
##
## Returns the normalized scope string for a given SCOPE and TARGET to be used
## in BLT macros.
##
## TARGET - Name of CMake Target that the property is being added to
##          Interface libraries and imported targets use INTERFACE scope.
## SCOPE  - case-insensitive scope string, defaults to PUBLIC
## OUT    - variable that is filled with the uppercased scope
##
##-----------------------------------------------------------------------------
function(blt_determine_scope)

    set(options)
    set(singleValueArgs TARGET SCOPE OUT)
    set(multiValueArgs )

    # Parse the arguments
    cmake_parse_arguments(arg "${options}" "${singleValueArgs}"
                        "${multiValueArgs}" ${ARGN} )

    # Convert to upper case and strip white space
    string(TOUPPER "${arg_SCOPE}" _uppercaseScope)
    string(STRIP "${_uppercaseScope}" _uppercaseScope )

    if("${_uppercaseScope}" STREQUAL "")
        # Default to public
        set(_uppercaseScope PUBLIC)
    elseif(NOT ("${_uppercaseScope}" STREQUAL "PUBLIC" OR
                "${_uppercaseScope}" STREQUAL "INTERFACE" OR
                "${_uppercaseScope}" STREQUAL "PRIVATE"))
        message(FATAL_ERROR "Given SCOPE (${arg_SCOPE}) is not valid, valid options are:"
                            "PUBLIC, INTERFACE, or PRIVATE")
    endif()

    if(TARGET ${arg_TARGET})
        get_property(_targetType TARGET ${arg_TARGET} PROPERTY TYPE)
        get_property(_targetImported TARGET ${arg_TARGET} PROPERTY IMPORTED)
        if("${_targetType}" STREQUAL "INTERFACE_LIBRARY" OR _targetImported)
            # Interface libraries and imported targets can only set INTERFACE
            if("${_uppercaseScope}" STREQUAL "PUBLIC" OR
               "${_uppercaseScope}" STREQUAL "INTERFACE")
                set(${arg_OUT} INTERFACE)
            else()
                message(FATAL_ERROR "Cannot set PRIVATE scope on target ${arg_TARGET}. "
                                    "Interface libraries and imported targets only "
                                    "accept INTERFACE scope.")
            endif()
        else()
            set(${arg_OUT} ${_uppercaseScope})
        endif()
    else()
        set(${arg_OUT} ${_uppercaseScope})
    endif()

    unset(_targetType)
    unset(_targetImported)
    unset(_uppercaseScope)

    _blt_return_outputs(${arg_OUT})
endfunction(blt_determine_scope)


##------------------------------------------------------------------------------
## blt_add_target_definitions(TO     <target>
##                            SCOPE  <PUBLIC (Default)| INTERFACE | PRIVATE>
##                            TARGET_DEFINITIONS [FOO [BAR ...]])
##
## Adds pre-processor definitions to the given target.
##------------------------------------------------------------------------------
function(blt_add_target_definitions)

    set(options)
    set(singleValueArgs TO SCOPE)
    set(multiValueArgs TARGET_DEFINITIONS)

    # Parse the arguments to the macro
    cmake_parse_arguments(arg
        "${options}" "${singleValueArgs}" "${multiValueArgs}" ${ARGN})

    # Sanity checks
    if(NOT TARGET ${arg_TO})
        message(FATAL_ERROR "Target ${arg_TO} passed to blt_add_target_definitions is not a valid cmake target")    
    endif()

    blt_determine_scope(TARGET ${arg_TO} SCOPE "${arg_SCOPE}" OUT _blt_add_target_definitions_scope)

    # Only add the flag if it is not empty
    string(STRIP "${arg_TARGET_DEFINITIONS}" _strippedDefs)
    if(NOT "${_strippedDefs}" STREQUAL "")
        _blt_target_usage(${arg_TO} ${_blt_add_target_definitions_scope} COMPILE_DEFINITIONS ${_strippedDefs})
    endif()

    unset(_blt_add_target_definitions_scope)
    unset(_strippedDefs)

endfunction(blt_add_target_definitions)


##------------------------------------------------------------------------------
## blt_add_target_compile_flags(TO    <target>
##                              SCOPE  <PUBLIC (Default)| INTERFACE | PRIVATE>
##                              FLAGS [FOO [BAR ...]])
##
## Adds compiler flags to a target (library, executable or interface) by 
## appending to the target's existing flags.
##------------------------------------------------------------------------------
function(blt_add_target_compile_flags)

    set(options)
    set(singleValuedArgs TO SCOPE)
    set(multiValuedArgs FLAGS)

    # Parse the arguments to the macro
    cmake_parse_arguments(arg
         "${options}" "${singleValuedArgs}" "${multiValuedArgs}" ${ARGN} )

    # Sanity checks
    if(NOT TARGET ${arg_TO})
        message(FATAL_ERROR "Target ${arg_TO} passed to blt_add_target_compile_flags is not a valid cmake target")    
    endif()

    blt_determine_scope(TARGET ${arg_TO} SCOPE "${arg_SCOPE}" OUT _blt_add_target_compile_flags_scope)

    # Only add the flag if it is not empty
    string(STRIP "${arg_FLAGS}" _strippedFlags)
    if(NOT "${_strippedFlags}" STREQUAL "")
        # "-DA=1 -DB=2" would otherwise reach the compiler as one quoted argument
        set(_blt_compile_options)
        foreach(_flag IN LISTS _strippedFlags)
            string(STRIP "${_flag}" _flag)
            if(NOT "${_flag}" MATCHES "^SHELL:" AND NOT "${_flag}" MATCHES "\\$<"
               AND NOT "${_flag}" MATCHES "[\"']"
               AND "${_flag}" MATCHES "[ \t]+-")
                list(APPEND _blt_compile_options "SHELL:${_flag}")
            elseif(NOT "${_flag}" STREQUAL "")
                list(APPEND _blt_compile_options "${_flag}")
            endif()
        endforeach()
        _blt_target_usage(${arg_TO} ${_blt_add_target_compile_flags_scope} COMPILE_OPTIONS ${_blt_compile_options})
    endif()

    unset(_strippedFlags)
    unset(_blt_add_target_compile_flags_scope)

endfunction(blt_add_target_compile_flags)


##------------------------------------------------------------------------------
## blt_find_target_dependencies(TARGET <target> TLIST <list name>)
##
## Store all target's dependencies (link libraries and interface link libraries)
## recursively in the variable name TLIST holds.
##------------------------------------------------------------------------------
function(blt_find_target_dependencies)
    set(options)
    set(singleValuedArgs TARGET TLIST)
    set(multiValuedArgs)

    # parse the arguments to the macro
    cmake_parse_arguments(arg
         "${options}" "${singleValuedArgs}" "${multiValuedArgs}" ${ARGN})

    # check for required arguments
    if(NOT DEFINED arg_TARGET)
        message(FATAL_ERROR "TARGET is a required parameter for the blt_find_target_dependencies macro")
    endif()

    if(NOT DEFINED arg_TLIST OR NOT DEFINED ${arg_TLIST})
        message(FATAL_ERROR "TLIST is a required parameter for the blt_find_target_dependencies macro")
    endif()

    set(_depends_on "")

    # Get dependencies if BLT registered library
    string(TOUPPER ${arg_TARGET} _target_upper)
    if(_BLT_${_target_upper}_IS_REGISTERED_LIBRARY)
        list(APPEND _depends_on "${_BLT_${_target_upper}_DEPENDS_ON}")
    endif()
    unset(_target_upper)

    # Get dependencies if CMake target
    if(TARGET ${arg_TARGET})
        get_property(_target_type TARGET ${arg_TARGET} PROPERTY TYPE)
        if(NOT "${_target_type}" STREQUAL "INTERFACE_LIBRARY")
            get_target_property(_propval ${arg_TARGET} LINK_LIBRARIES)
            if(_propval)
                list(APPEND _depends_on ${_propval})
            endif()
        endif()

        # get interface link libraries
        get_target_property(_propval ${arg_TARGET} INTERFACE_LINK_LIBRARIES)
        if (_propval)
            list(APPEND _depends_on ${_propval})
        endif()
    endif()

    blt_list_remove_duplicates(TO _depends_on)
    foreach(t ${_depends_on})
        if (NOT "${t}" IN_LIST ${arg_TLIST})
            list(APPEND ${arg_TLIST} ${t})
            blt_find_target_dependencies(TARGET ${t} TLIST ${arg_TLIST})
        endif()
    endforeach()

    unset(_depends_on)

    _blt_return_outputs(${arg_TLIST})
endfunction(blt_find_target_dependencies)


##------------------------------------------------------------------------------
## blt_convert_to_system_includes(TARGET   <target>
##                                TARGETS  [<target>...]
##                                CHILDREN [TRUE|FALSE]
##                                [QUIET])
##
## Converts existing interface includes to system interface includes.
##
## Note: The argument ``TARGET`` will be deprecated in the near future. Until then,
## if both ``TARGET`` and ``TARGETS`` is given, all given target include
## directories will be converted.
##
##------------------------------------------------------------------------------
function(blt_convert_to_system_includes)
    set(options QUIET)
    set(singleValuedArgs CHILDREN TARGET)
    set(multiValuedArgs TARGETS)

    ## parse the arguments to the macro
    cmake_parse_arguments(arg
        "${options}" "${singleValuedArgs}" "${multiValuedArgs}" ${ARGN})

    if(NOT DEFINED arg_TARGET AND NOT DEFINED arg_TARGETS)
        message(FATAL_ERROR "Neither required TARGET or TARGETS parameters for the blt_convert_to_system_includes macro were provided.")
    endif()

    if(DEFINED arg_TARGET)
        list(APPEND arg_TARGETS ${arg_TARGET})
    endif()

    if(NOT DEFINED arg_TARGETS)
        message(FATAL_ERROR "TARGETS is a required parameter for the blt_convert_to_system_includes macro.")
    endif()

    if(NOT DEFINED arg_CHILDREN)
        set(arg_CHILDREN FALSE)
    endif()

    # PGI does not support -isystem
    if(NOT "${CMAKE_CXX_COMPILER_ID}" STREQUAL "PGI")
        set(_target_list "")

        foreach(_target ${arg_TARGETS})
            string(TOUPPER ${_target} _target_upper)

            if(TARGET ${_target} OR _BLT_${_target_upper}_IS_REGISTERED_LIBRARY)
                if(${arg_CHILDREN})
                    blt_find_target_dependencies(TARGET ${_target} TLIST _target_list)
                endif()

                list(APPEND _target_list ${_target})
            elseif(NOT ${arg_QUIET})
                message(WARNING "${_target} does not exist!")
            endif()

            unset(_target_upper)
        endforeach()

        blt_list_remove_duplicates(TO _target_list)

        foreach(_target ${_target_list})
            if(TARGET ${_target})
                # Handle CMake target
                get_target_property(_interface_include_dirs
                                    ${_target}
                                    INTERFACE_INCLUDE_DIRECTORIES)

                # Don't update properties if the target had no interface include directories
                if(_interface_include_dirs)
                    # Clear previous value in INTERFACE_INCLUDE_DIRECTORIES
                    # so it is not doubled by target_include_directories
                    set_target_properties(${_target}
                                          PROPERTIES
                                          INTERFACE_INCLUDE_DIRECTORIES "")

                    target_include_directories(${_target}
                                               SYSTEM
                                               INTERFACE
                                               ${_interface_include_dirs})
                endif()

                unset(_interface_include_dirs)
            else()
                string(TOUPPER ${_target} _target_upper)

                if(_BLT_${_target_upper}_IS_REGISTERED_LIBRARY)
                    # Handle BLT registered target
                    set(_BLT_${_target_upper}_TREAT_INCLUDES_AS_SYSTEM TRUE)
                endif()

                unset(_target_upper)
            endif()
        endforeach()

        unset(_target_list)
     elseif(NOT ${arg_QUIET})
        message(WARNING "PGI compiler does not support system includes")
     endif()
endfunction(blt_convert_to_system_includes)


##------------------------------------------------------------------------------
## blt_patch_target( NAME <targetname>
##                   DEPENDS_ON [dep1 [dep2 ...]]
##                   INCLUDES [include1 [include2 ...]]
##                   LIBRARIES [lib1 [lib2 ...]]
##                   TREAT_INCLUDES_AS_SYSTEM [ON|OFF]
##                   FORTRAN_MODULES [ path1 [ path2 ..]]
##                   COMPILE_FLAGS [ flag1 [ flag2 ..]]
##                   LINK_FLAGS [ flag1 [ flag2 ..]]
##                   DEFINES [def1 [def2 ...]] )
##
## Modifies an existing CMake target - sets PUBLIC visibility except for imported
## targets and INTERFACE libraries, which use INTERFACE visibility
##------------------------------------------------------------------------------
function(blt_patch_target)
    set(options)
    set(singleValueArgs NAME TREAT_INCLUDES_AS_SYSTEM)
    set(multiValueArgs INCLUDES 
                       DEPENDS_ON
                       LIBRARIES
                       FORTRAN_MODULES
                       COMPILE_FLAGS
                       LINK_FLAGS
                       DEFINES )

    ## parse the arguments
    cmake_parse_arguments(arg
        "${options}" "${singleValueArgs}" "${multiValueArgs}" ${ARGN} )

    # Input checks
    if( "${arg_NAME}" STREQUAL "" )
        message(FATAL_ERROR "blt_patch_target() must be called with argument NAME <name>")
    endif()

    if (NOT TARGET ${arg_NAME})
        message(FATAL_ERROR "blt_patch_target() NAME argument must be a native CMake target")
    endif()

    # Determine scope: PUBLIC by default, INTERFACE for imported targets and interface libraries.
    blt_determine_scope(TARGET ${arg_NAME} OUT _blt_patch_target_scope)
    get_target_property(_target_type ${arg_NAME} TYPE)

    # LIBRARIES and DEPENDS_ON are kept separate in case different logic is needed for
    # the library itself versus its dependencies
    set(_libs_to_link "")
    if( arg_LIBRARIES )
        list(APPEND _libs_to_link ${arg_LIBRARIES})
    endif()

    # TODO: This won't expand BLT-registered libraries
    if( arg_DEPENDS_ON )
        list(APPEND _libs_to_link ${arg_DEPENDS_ON})
    endif()

    target_link_libraries(${arg_NAME} ${_blt_patch_target_scope} ${_libs_to_link})
        
    if( arg_INCLUDES )
        _blt_target_usage(${arg_NAME} ${_blt_patch_target_scope} INCLUDE_DIRECTORIES ${arg_INCLUDES})
    endif()

    if(${arg_TREAT_INCLUDES_AS_SYSTEM})
        blt_convert_to_system_includes(TARGETS ${arg_NAME})
    endif()

    # FIXME: Is this all that's needed?
    if( arg_FORTRAN_MODULES )
        _blt_target_usage(${arg_NAME} ${_blt_patch_target_scope} INCLUDE_DIRECTORIES ${arg_FORTRAN_MODULES})
    endif()

    if( arg_COMPILE_FLAGS )
        blt_add_target_compile_flags(TO ${arg_NAME} 
                                     SCOPE ${_blt_patch_target_scope}
                                     FLAGS ${arg_COMPILE_FLAGS})
    endif()
    
    if( arg_LINK_FLAGS )
        blt_add_target_link_flags(TO ${arg_NAME} 
                                  SCOPE ${_blt_patch_target_scope}
                                  FLAGS ${arg_LINK_FLAGS})
    endif()
    
    if( arg_DEFINES )
        blt_add_target_definitions(TO ${arg_NAME} 
                                   SCOPE ${_blt_patch_target_scope}
                                   TARGET_DEFINITIONS ${arg_DEFINES})
    endif()

    unset(_blt_patch_target_scope)

endfunction(blt_patch_target)


##------------------------------------------------------------------------------
## blt_import_library( NAME <libname>
##                     LIBRARIES [lib1 [lib2 ...]]
##                     DEPENDS_ON [dep1 [dep2 ...]]
##                     INCLUDES [include1 [include2 ...]]
##                     TREAT_INCLUDES_AS_SYSTEM [ON|OFF]
##                     FORTRAN_MODULES [ path1 [ path2 ..]]
##                     COMPILE_FLAGS [ flag1 [ flag2 ..]]
##                     LINK_FLAGS [ flag1 [ flag2 ..]]
##                     DEFINES [def1 [def2 ...]] 
##                     GLOBAL [ON|OFF]
##                     EXPORTABLE [ON|OFF])
##
## Imports a library as a CMake target
##------------------------------------------------------------------------------
function(blt_import_library)
    set(options)
    set(singleValueArgs NAME TREAT_INCLUDES_AS_SYSTEM GLOBAL EXPORTABLE)
    set(multiValueArgs LIBRARIES
                       INCLUDES 
                       DEPENDS_ON
                       FORTRAN_MODULES
                       COMPILE_FLAGS
                       LINK_FLAGS
                       DEFINES )

    ## parse the arguments
    cmake_parse_arguments(arg
        "${options}" "${singleValueArgs}" "${multiValueArgs}" ${ARGN} )

    # Input checks
    if( "${arg_NAME}" STREQUAL "" )
        message(FATAL_ERROR "blt_import_library() must be called with argument NAME <name>")
    endif()

    if(${arg_EXPORTABLE})
        if(${arg_GLOBAL})
            message(FATAL_ERROR "blt_import_library: EXPORTABLE targets cannot be GLOBAL")
        endif()
        add_library(${arg_NAME} INTERFACE)
    elseif(${arg_GLOBAL})
        add_library(${arg_NAME} INTERFACE IMPORTED GLOBAL)
    else()
        add_library(${arg_NAME} INTERFACE IMPORTED)
    endif()

    blt_patch_target(
        NAME       ${arg_NAME}
        LIBRARIES  ${arg_LIBRARIES}
        DEPENDS_ON ${arg_DEPENDS_ON}
        INCLUDES   ${arg_INCLUDES}
        DEFINES    ${arg_DEFINES}
        TREAT_INCLUDES_AS_SYSTEM ${arg_TREAT_INCLUDES_AS_SYSTEM}
        FORTRAN_MODULES ${arg_FORTRAN_MODULES}
        COMPILE_FLAGS ${arg_COMPILE_FLAGS}
        LINK_FLAGS ${arg_LINK_FLAGS}
    )
endfunction(blt_import_library)
