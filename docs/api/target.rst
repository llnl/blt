.. # Copyright (c) Lawrence Livermore National Security, LLC and other
.. # BLT Project Developers. See the top-level LICENSE file for details
.. #
.. # SPDX-License-Identifier: (BSD-3-Clause)

Target Macros
=============

.. _blt_add_benchmark:

blt_add_benchmark
~~~~~~~~~~~~~~~~~

.. code-block:: cmake

    blt_add_benchmark( NAME              [name]
                       COMMAND           [command]
                       NUM_MPI_TASKS     [n]
                       NUM_OMP_THREADS   [n]
                       CONFIGURATIONS    [config1 [config2...]]
                       WORKING_DIRECTORY [dir])

Adds a benchmark to the project.

NAME
  Name that CTest reports.

COMMAND
  Command line that will be used to run the test and can include arguments.

NUM_MPI_TASKS
  Indicates this is an MPI test and how many MPI tasks to use.

NUM_OMP_THREADS
  Indicates this test requires the defined environment variable ``OMP_NUM_THREADS``
  set to the given variable.

CONFIGURATIONS
  Optionally set additional CTest configuration(s) for this test. Benchmark tests
  will always be added to the ``Benchmark`` CTest configuration.

WORKING_DIRECTORY
  Set the test property ``WORKING_DIRECTORY`` in which to execute the test. If
  not specified, the test will be run in ``CMAKE_CURRENT_BINARY_DIR``. The working
  directory may be specified using generator expressions.

This macro adds a benchmark test to the ``Benchmark`` CTest configuration
which can be run by the ``run_benchmarks`` build target.  These tests are
not run when you use the regular ``test`` build target.  The ``run_benchmarks``
build target will not run regular tests.

Multi-config generators (Visual Studio, Xcode, Ninja Multi-Config) have no
``Benchmark`` configuration, so there benchmarks are registered for the build
configurations and reported as skipped by a regular ``ctest`` run.  They run
through the ``run_benchmarks`` target, or when the ``BLT_RUN_BENCHMARKS``
environment variable is set (e.g. ``BLT_RUN_BENCHMARKS=1 ctest -C Release -L Benchmark``).

This macro is just a thin wrapper around :ref:`blt_add_test` and assists
with building up the correct command line for running the benchmark.  For more
information see :ref:`blt_add_test`.

The underlying executable should be previously added to the build system
with :ref:`blt_add_executable`. It should include the necessary benchmarking
library in its ``DEPENDS_ON`` list.

Any calls to this macro should be guarded with ``ENABLE_BENCHMARKS`` unless this option
is always on in your build project.

If ``NUM_OMP_THREADS`` is given, this macro will set the environment variable ``OMP_NUM_THREADS``
before running this test.  This is done by appending to the CMake tests property.

.. note::
  BLT provides a built-in Google Benchmark that is enabled by default if you set
  ``ENABLE_BENCHMARKS=ON`` and can be turned off with the option ``ENABLE_GBENCHMARK``.

.. code-block:: cmake
    :caption: **Example**
    :linenos:

    if(ENABLE_BENCHMARKS)
        blt_add_executable(NAME    component_benchmark
                           SOURCES my_benchmark.cpp
                           DEPENDS gbenchmark)
        blt_add_benchmark(
             NAME    component_benchmark
             COMMAND component_benchmark "--benchmark_min_time=0.0001s --v=3 --benchmark_format=json")
    endif()


.. _blt_add_executable:

blt_add_executable
~~~~~~~~~~~~~~~~~~

.. code-block:: cmake

    blt_add_executable( NAME        <name>
                        SOURCES     [source1 [source2 ...]]
                        HEADERS     [header1 [header2 ...]]
                        INCLUDES    [dir1 [dir2 ...]]
                        DEFINES     [define1 [define2 ...]]
                        DEPENDS_ON  [dep1 [dep2 ...]]
                        OUTPUT_DIR  [dir]
                        OUTPUT_NAME [name]
                        FOLDER      [name]
                        PRECOMPILE_HEADERS [header1 [header2 ...]]
                        REUSE_PCH_FROM     [target]
                        UNITY_BUILD        [ON | OFF])

Adds an executable target to the project.

NAME
  Name of the created CMake target

SOURCES
  List of all sources to be added

HEADERS
  List of all headers to be added

INCLUDES
  List of include directories both used by this target and inherited by dependent
  targets

DEFINES
  List of compiler defines both used by this target and inherited by dependent
  targets

DEPENDS_ON
  List of CMake targets and BLT registered libraries that this target
  depends on

OUTPUT_DIR
  Directory that this target will built to, defaults to bin

OUTPUT_NAME
  Override built file name of the executable (defaults to ``<name>``)

FOLDER
  Name of the IDE folder to ease organization

PRECOMPILE_HEADERS
  Headers to precompile for this target with ``target_precompile_headers`` (requires CMake 3.16+)

REUSE_PCH_FROM
  Reuse the precompiled headers of another target instead of building new ones
  (requires CMake 3.16+). Cannot be combined with ``PRECOMPILE_HEADERS``. Both
  targets must be compiled with compatible flags; for example clang rejects reusing
  a library's precompiled header (built with ``-fPIC``) in an executable (``-fPIE``).

UNITY_BUILD
  ``ON`` or ``OFF`` to enable or disable a unity (jumbo) build for this target
  (requires CMake 3.16+). If not given, the target follows ``CMAKE_UNITY_BUILD``.

Adds an executable target, called ``<name>``, to be built from the given sources.
It also adds the given ``INCLUDES`` and ``DEFINES`` from the parameters to this macro
and adds all inherited information from the list given by ``DEPENDS_ON``.  This
macro creates a true CMake target that can be altered by other CMake commands
like normal, such as ``set_target_property()``.  It also adds ``SOURCES`` and ``HEADERS``
to the library for build system dependency tracking and IDE folder support.

``OUTPUT_NAME`` is useful when multiple CMake targets with the same name need to be
created by different targets.

.. note::
  If the first entry in ``SOURCES`` is a Fortran source file, the fortran linker
  is used, via setting the CMake target property ``LINKER_LANGUAGE`` to Fortran.

.. note::
  The ``FOLDER`` option is only used when ``ENABLE_FOLDERS`` is ``ON`` and when the
  CMake generator supports this feature and will otherwise be ignored.


.. _blt_add_library:

blt_add_library
~~~~~~~~~~~~~~~

.. code-block:: cmake

    blt_add_library( NAME         <libname>
                     SOURCES      [source1 [source2 ...]]
                     HEADERS      [header1 [header2 ...]]
                     INCLUDES     [dir1 [dir2 ...]]
                     DEFINES      [define1 [define2 ...]]
                     DEPENDS_ON   [dep1 ...]
                     OUTPUT_NAME  [name]
                     OUTPUT_DIR   [dir]
                     SHARED       [TRUE | FALSE]
                     OBJECT       [TRUE | FALSE]
                     CLEAR_PREFIX [TRUE | FALSE]
                     FOLDER       [name]
                     PRECOMPILE_HEADERS [header1 [header2 ...]]
                     REUSE_PCH_FROM     [target]
                     UNITY_BUILD        [ON | OFF])

Adds a library target to your project.

NAME
  Name of the created CMake target

SOURCES
  List of all sources to be added

HEADERS
  List of all headers to be added

INCLUDES
  List of include directories both used by this target and inherited by dependent
  targets

DEFINES
  List of compiler defines both used by this target and inherited by dependent
  targets

DEPENDS_ON
  List of CMake targets and BLT registered libraries that this library
  depends on

OUTPUT_NAME
  Override built file name of the library (defaults to ``<name>``)

OUTPUT_DIR
  Directory that this target will built to

SHARED
  Builds library as shared and overrides global ``BUILD_SHARED_LIBS`` (defaults to ``OFF``)

OBJECT
  Create an Object library

CLEAR_PREFIX
  Removes library prefix (defaults to ``lib`` on linux)

FOLDER
  Name of the IDE folder to ease organization

PRECOMPILE_HEADERS
  Headers to precompile for this target with ``target_precompile_headers`` (requires CMake 3.16+)

REUSE_PCH_FROM
  Reuse the precompiled headers of another target instead of building new ones
  (requires CMake 3.16+). Cannot be combined with ``PRECOMPILE_HEADERS``. Both
  targets must be compiled with compatible flags; for example clang rejects reusing
  a library's precompiled header (built with ``-fPIC``) in an executable (``-fPIE``).

UNITY_BUILD
  ``ON`` or ``OFF`` to enable or disable a unity (jumbo) build for this target
  (requires CMake 3.16+). If not given, the target follows ``CMAKE_UNITY_BUILD``.
  Ignored for header-only libraries.

This macro creates a true CMake target that can be altered by other CMake commands
like normal, such as ``set_target_property()``.  It also adds ``SOURCES`` and ``HEADERS``
to the library for build system dependency tracking and IDE folder support.

This macro supports three types of libraries automatically: normal, header-only,
or object.

Normal libraries are libraries that have sources that are compiled and linked into a single
library and have headers that go along with them (unless it's a Fortran library).

Header-only libraries are useful when you do not want the library separately compiled or
are using C++ templates that require the library's user to instantiate them. These libraries
have headers but no sources. To create a header-only library (CMake calls them ``INTERFACE`` libraries),
simply list all headers under the ``HEADERS`` argument and do not specify ``SOURCES``
(because there aren't any). Header-only libraries can have dependencies like compiled libraries.
These will be propagated to targets that depend on the header-only library.

Object libraries are basically a collection of compiled source files that are not
archived or linked. They are sometimes useful when you want to solve complicated linking
problems (like circular dependencies) or when you want to combine smaller libraries into
one larger library but don't want the linker to remove unused symbols. Unlike regular CMake
object libraries you do not have to use the ``$<TARGET_OBJECTS:<libname>>`` syntax, you can just
use ``<libname>`` with BLT macros.  Unless you have a good reason don't use Object libraries.

.. note::
  Due to necessary record keeping, BLT Object libraries need to be defined by :ref:`blt_add_library` before
  they are used in any ``DEPENDS_ON`` list. They also do not follow CMake's normal transitivity rules.
  This is due to CMake requiring you install the individual object files if you install the
  target that uses them. BLT manually adds the ``INTERFACE`` target properties to get around this.

This macro uses the ``BUILD_SHARED_LIBS``, which is defaulted to ``OFF``, to determine
whether the library will be built as shared or static. The optional boolean
``SHARED`` argument can be used to override this choice.

If given a ``DEPENDS_ON`` argument, this macro will inherit the necessary information
from all targets given in the list.  This includes CMake targets as well as any
BLT registered libraries already defined via :ref:`blt_register_library`.  To ease
use, all information is used by this library and inherited by anything depending on this
library (CMake ``PUBLIC`` inheritance).

``OUTPUT_NAME`` is useful when multiple libraries with the same name need to be created
by different targets. For example, you might want to build both a shared and static
library in the same build instead of building twice, once with ``BUILD_SHARED_LIBS`` set to ``ON``
and then with ``OFF``. ``NAME`` is the CMake target name, ``OUTPUT_NAME`` is the created library name.

.. note::
  The ``FOLDER`` option is only used when ``ENABLE_FOLDERS`` is ``ON`` and when the CMake generator
  supports this feature and will otherwise be ignored.


.. _blt_add_test:

blt_add_test
~~~~~~~~~~~~

.. code-block:: cmake

    blt_add_test( NAME              [name]
                  COMMAND           [command]
                  NUM_MPI_TASKS     [n]
                  NUM_OMP_THREADS   [n]
                  CONFIGURATIONS    [config1 [config2...]]
                  WORKING_DIRECTORY [dir])

Adds a test to the project.

NAME
  Name that CTest reports.

COMMAND
  Command line that will be used to run the test and can include arguments.

NUM_MPI_TASKS
  Indicates this is an MPI test and how many MPI tasks to use.

NUM_OMP_THREADS
  Indicates this test requires the defined environment variable ``OMP_NUM_THREADS``
  set to the given variable.

CONFIGURATIONS
  Set the CTest configuration for this test.  When not specified, the test
  will be added to the default CTest configuration.

WORKING_DIRECTORY
  Set the test property ``WORKING_DIRECTORY`` in which to execute the test. If
  not specified, the test will be run in ``CMAKE_CURRENT_BINARY_DIR``. The working
  directory may be specified using generator expressions.

This macro adds the named test to CTest, which is run by the build target ``test``. This macro
does not build the executable and requires a prior call to :ref:`blt_add_executable`.

This macro assists with building up the correct command line. It will prepend
the ``RUNTIME_OUTPUT_DIRECTORY`` target property to the executable.

If ``NUM_MPI_TASKS`` is given or ``ENABLE_WRAP_ALL_TESTS_WITH_MPIEXEC`` is set, the macro
will appropriately use ``MPIEXEC``, ``MPIEXEC_NUMPROC_FLAG``, and ``BLT_MPI_COMMAND_APPEND``
to create the MPI run line.

``MPIEXEC`` and ``MPIEXEC_NUMPROC_FLAG`` are filled in by CMake's ``FindMPI.cmake`` but can
be overwritten in your host-config specific to your platform. ``BLT_MPI_COMMAND_APPEND``
is useful on machines that require extra arguments to ``MPIEXEC``.

If ``NUM_OMP_THREADS`` is given, this macro will set the environment variable ``OMP_NUM_THREADS``
before running this test.  This is done by appending to the CMake tests property.

.. note::
  If you do not require this macros command line assistance, you can call CMake's
  ``add_test()`` directly. For example, you may have a script checked into your
  repository you wish to run as a test instead of an executable you built as a part
  of your build system.

Any calls to this macro should be guarded with ``ENABLE_TESTS`` unless this option
is always on in your build project.

.. code-block:: cmake
    :caption: **Example**
    :linenos:

    if (ENABLE_TESTS)
        blt_add_executable(NAME    my_test
                           SOURCES my_test.cpp)
        blt_add_test(NAME    my_test
                     COMMAND my_test --with-some-argument)
    endif()


.. _blt_patch_target:

blt_patch_target
~~~~~~~~~~~~~~~~

.. code-block:: cmake

    blt_patch_target( NAME                     <targetname>
                      DEPENDS_ON               [dep1 [dep2 ...]]
                      INCLUDES                 [include1 [include2 ...]]
                      TREAT_INCLUDES_AS_SYSTEM [ON|OFF]
                      FORTRAN_MODULES          [path1 [path2 ..]]
                      LIBRARIES                [lib1 [lib2 ...]]
                      COMPILE_FLAGS            [flag1 [flag2 ..]]
                      LINK_FLAGS               [flag1 [flag2 ..]]
                      DEFINES                  [def1 [def2 ...]] )

Modifies the properties of an existing target using the widest scope appropriate
for its target type.

NAME
  Name of the CMake target to patch

DEPENDS_ON
  CMake targets to add as link dependencies

INCLUDES
  Include directories to add to the target

TREAT_INCLUDES_AS_SYSTEM
  Whether to inform the compiler to treat this target's include paths
  as system headers - this applies to all include paths for the target,
  not just those specified in the ``INCLUDES`` parameter.  Only some
  compilers support this. This is useful if the headers generate warnings
  you want to not have them reported in your build. This defaults to ``OFF``.

FORTRAN_MODULES
  Fortran module directories to add as include directories

LIBRARIES
  CMake targets and library files (.a/.so/.lib/.dll) to add as link dependencies.

COMPILE_FLAGS
  Compiler flags to add to the target

LINK_FLAGS
  Linker flags to add to the target

DEFINES
  Preprocessor definitions to add to the target

This macro updates the properties of a previously created CMake target according
to the arguments supplied. It does not create targets.

The ``PUBLIC`` scope applies properties to the target and passes them to
consumers. The ``INTERFACE`` scope passes properties to consumers only.
Non-imported executables and libraries built by the project use ``PUBLIC``
scope. Interface libraries and all imported targets use ``INTERFACE`` scope.

.. list-table:: Scope used by ``blt_patch_target``
   :header-rows: 1

   * - Target type
     - Non-imported
     - Imported
   * - ``EXECUTABLE``
     - ``PUBLIC``
     - ``INTERFACE``
   * - ``STATIC_LIBRARY``
     - ``PUBLIC``
     - ``INTERFACE``
   * - ``SHARED_LIBRARY``
     - ``PUBLIC``
     - ``INTERFACE``
   * - ``MODULE_LIBRARY``
     - ``PUBLIC``
     - ``INTERFACE``
   * - ``OBJECT_LIBRARY``
     - ``PUBLIC``
     - ``INTERFACE``
   * - ``INTERFACE_LIBRARY``
     - ``INTERFACE``
     - ``INTERFACE``
   * - ``UNKNOWN_LIBRARY``
     - Not applicable
     - ``INTERFACE``

.. warning::
  The ``DEPENDS_ON`` and ``LIBRARIES`` parameters cannot be used when patching a target
  declared in a separate directory unless CMake policy CMP0079 has been set.


.. _blt_import_library:

blt_import_library
~~~~~~~~~~~~~~~~~~

.. code-block:: cmake

    blt_import_library( NAME                     <libname>
                        DEPENDS_ON               [dep1 [dep2 ...]]
                        INCLUDES                 [include1 [include2 ...]]
                        TREAT_INCLUDES_AS_SYSTEM [ON|OFF]
                        FORTRAN_MODULES          [path1 [path2 ..]]
                        LIBRARIES                [lib1 [lib2 ...]]
                        COMPILE_FLAGS            [flag1 [flag2 ..]]
                        LINK_FLAGS               [flag1 [flag2 ..]]
                        DEFINES                  [def1 [def2 ...]]
                        GLOBAL                   [ON|OFF]
                        EXPORTABLE               [ON|OFF])

Creates a CMake target from build artifacts and system files generated outside of this build system.

NAME
  Name of the created CMake target

DEPENDS_ON
  List of CMake targets that this library depends on

INCLUDES
  List of include directories to be inherited by dependent targets

TREAT_INCLUDES_AS_SYSTEM
  Whether to inform the compiler to treat this library's include paths
  as system headers

FORTRAN_MODULES
  Fortran module directories to be inherited by dependent targets

LIBRARIES
  List of CMake targets and library files (.a/.so/.lib/.dll) that make up
  this library

COMPILE_FLAGS
  List of compiler flags to be inherited by dependent targets

LINK_FLAGS
  List of linker flags to be inherited by dependent targets

DEFINES
  List of compiler defines to be inherited by dependent targets

GLOBAL
  Whether to extend the visibility of the created library to global scope

EXPORTABLE
  Whether the created target should be exportable and ``install``-able

Allows libraries not built with CMake to be imported as native CMake targets
in order to take full advantage of CMake's transitive dependency resolution.

For example, a ``Find<library>.cmake`` may set only the variables ``<library>_LIBRARIES``
(which might contain the .a/.so/.lib/.dll file for the library itself, and the libraries it
depends on) and ``<library>_INCLUDES`` (which might contain the include directories required
to use the library).  Instead of using these variables directly every time they are needed,
they could instead be built into a CMake target.  It also allows for compiler and linker
options to be associated with the library.

As with BLT-registered libraries, it can be added to the ``DEPENDS_ON`` parameter
when building another target or to ``target_link_libraries()`` to transitively add in
all includes, libraries, flags, and definitions associated with the imported library.

The ``EXPORTABLE`` option is intended to be used to simplify the process of exporting a project.
Instead of handwriting package location logic in a CMake package configuration file, the
``EXPORTABLE`` targets can be exported with the targets defined by the project.

.. note::
  Libraries marked ``EXPORTABLE`` cannot also be marked ``GLOBAL``.  They also
  must be added to any export set that includes a target that depends on the
  ``EXPORTABLE`` library.

.. note::
  It is highly recommended that ``EXPORTABLE`` imported targets be installed with a
  project-specific namespace/prefix, either with the ``NAMESPACE`` option of CMake's
  ``install()`` command, or the ``EXPORT_NAME`` target property.  This mitigates the
  risk of conflicting target names.

In CMake terms, the imported libraries will be ``INTERFACE`` libraries.

This does not actually build a library.  This is strictly to ease use after
discovering it on your system or building it yourself inside your project.


.. _blt_register_library:

blt_register_library
~~~~~~~~~~~~~~~~~~~~

.. code-block:: cmake

    blt_register_library( NAME                     <libname>
                          DEPENDS_ON               [dep1 [dep2 ...]]
                          INCLUDES                 [include1 [include2 ...]]
                          TREAT_INCLUDES_AS_SYSTEM [ON|OFF]
                          FORTRAN_MODULES          [path1 [path2 ..]]
                          LIBRARIES                [lib1 [lib2 ...]]
                          COMPILE_FLAGS            [flag1 [flag2 ..]]
                          LINK_FLAGS               [flag1 [flag2 ..]]
                          DEFINES                  [def1 [def2 ...]] )

Registers a library to the project to ease use in other BLT macro calls.

Stores information about a library in a specific way that is easily recalled
in other macros.  For example, after registering gtest, you can add gtest to
the ``DEPENDS_ON`` in your :ref:`blt_add_executable` call and it will add the
``INCLUDES`` and ``LIBRARIES`` to that executable.

.. note::
  In general, this macro should be avoided unless absolutely necessary, as it
  does not create a native CMake target.  If the library to register already exists
  as a CMake target, consider using :ref:`blt_patch_target`. Otherwise, consider using
  :ref:`blt_import_library`.  These options are insufficient in some circumstances, for example,
  if it is necessary to add libraries to a CMake library target declared in another
  directory while keeping the modified target usable with the same name as the original
  target.  In this case :ref:`blt_register_library` is the only option.

.. note::
  The ``OBJECT`` parameter is for internal BLT support for object libraries
  and is not for users.  Object libraries are created using :ref:`blt_add_library`.

Internally created variables (NAME = "foo"):
    | _BLT_FOO_IS_REGISTERED_LIBRARY
    | _BLT_FOO_IS_OBJECT_LIBRARY
    | _BLT_FOO_DEPENDS_ON
    | _BLT_FOO_INCLUDES
    | _BLT_FOO_TREAT_INCLUDES_AS_SYSTEM
    | _BLT_FOO_FORTRAN_MODULES
    | _BLT_FOO_LIBRARIES
    | _BLT_FOO_COMPILE_FLAGS
    | _BLT_FOO_LINK_FLAGS
    | _BLT_FOO_DEFINES

Internal variable names are prefixed with ``_`` to avoid collision with input parameters.

.. _blt_export_tpl_targets:

blt_export_tpl_targets
~~~~~~~~~~~~~~~~~~~~~~

.. code-block:: cmake

    blt_export_tpl_targets(EXPORT  <export-set-name>
                           [NAMESPACE <namespace>])

.. warning::
    This macro and the ``BLT_EXPORT_THIRDPARTY`` export-set workflow are now
    deprecated in favor of ``blt_install_tpl_setups`` due to problems with
    evaluating generator expressions early.

Install BLT-provided third-party library targets to the given export set.

EXPORT
  CMake export set the targets are being added to

NAMESPACE
  Namespace prefix for each exported target

This macro will add all the enabled third-party library targets (e.g. targets
corresponding to ``blt::cuda``, ``blt::hip``, ``blt::mpi``, etc.) to the given
export set, with the optional namespace. This allows downstream projects to
import and use any targets that depend on BLT targets, without the downstream
project itself requiring the use of BLT.

.. note::
  It is highly recommended that the NAMESPACE argument is used to ensure that
  the targets are given a unique prefix that will reduce the chance of
  conflicts.

.. blt_install_tpl_setups:

blt_install_tpl_setups
~~~~~~~~~~~~~~~~~~~~~~

.. code-block:: cmake

    blt_install_tpl_setups(DESTINATION <dir>)

.. warning::
    This macro is experimental until BLT's CI pipelines can be updated to provide adequate test coverage.

Install CMake files for configuring and importing BLT's third-party library (TPL) targets in downstream projects.

DESTINATION
  Directory relative to the project's installation directory where the installed BLT setup files will end up.

This macro will install setup files used to recreate the necessary BLT targets OpenMP, MPI, CUDA, and HIP.

The installed setup files are the same files that originally created the BLT targets and will recreate the
same process in your downstream projects. These call the necessary `find_packages` for each needed target
and populate them with the necessary target information, such as compile and link flags. The BLT targets
are then recreated via ``blt_import_library``.  ``BLTSetupTargets.cmake`` MUST be included from your project
created config file, such as ``<lowercasePackageName>-config.cmake`` or ``<PackageName>Config.cmake``.
For example, as long as you called this macro with the same ``DESTINATION`` as your exported project targets,
``include(${CMAKE_CURRENT_LIST_DIR}/BLTSetupTargets.cmake)`` will recreate the BLT targets in a downstream project.

.. note::
  This macro is meant to replace ``blt_export_tpl_targets`` as the favored way to configure TPLs
  for use by projects downstream.  An internal flag makes it impossible to call both from the same
  project.
