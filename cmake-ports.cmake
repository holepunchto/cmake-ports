include_guard()

find_package(cmake-fetch REQUIRED PATHS node_modules/cmake-fetch)
find_package(cmake-meson REQUIRED PATHS node_modules/cmake-meson)
find_package(cmake-zig REQUIRED PATHS node_modules/cmake-zig)

set(ports_module_dir "${CMAKE_CURRENT_LIST_DIR}")

cmake_host_system_information(RESULT jobs QUERY NUMBER_OF_LOGICAL_CORES)

if(jobs EQUAL 0)
  set(jobs 1)
endif()

macro(configure_cmake_port)
  set(cmake_args
    -S "${prefix}/src/${target}"
    -B "${prefix}/src/${target}-build"
    -G ${CMAKE_GENERATOR}
    -DCMAKE_BUILD_TYPE=${CMAKE_BUILD_TYPE}
    -DCMAKE_MESSAGE_LOG_LEVEL=${CMAKE_MESSAGE_LOG_LEVEL}
    "-DCMAKE_INSTALL_PREFIX=$<PATH:CMAKE_PATH,${prefix}>"
    "-DCMAKE_MAKE_PROGRAM=$<PATH:CMAKE_PATH,${CMAKE_MAKE_PROGRAM}>"
  )

  # A port for the host is configured with the toolchain of the host, if the
  # project gives one, and otherwise without a toolchain, so that CMake finds
  # the compilers of the host instead.
  if(ARGV_HOST)
    if(CMAKE_HOST_TOOLCHAIN_FILE)
      list(APPEND cmake_args
        "-DCMAKE_TOOLCHAIN_FILE=$<PATH:CMAKE_PATH,${CMAKE_HOST_TOOLCHAIN_FILE}>"
      )
    endif()
  else()
    list(APPEND cmake_args
      "-DCMAKE_TOOLCHAIN_FILE=$<PATH:CMAKE_PATH,${CMAKE_TOOLCHAIN_FILE}>"
    )

    if(ANDROID)
      if(DEFINED ANDROID_PLATFORM)
        list(APPEND cmake_args
          -DANDROID_PLATFORM=${ANDROID_PLATFORM}
        )
      endif()

      if(DEFINED ANDROID_STL)
        list(APPEND cmake_args
          -DANDROID_STL=${ANDROID_STL}
        )
      endif()
    endif()

    if(APPLE AND CMAKE_OSX_DEPLOYMENT_TARGET)
      list(APPEND cmake_args
        -DCMAKE_OSX_DEPLOYMENT_TARGET=${CMAKE_OSX_DEPLOYMENT_TARGET}
      )
    endif()
  endif()

  if((APPLE AND NOT ARGV_HOST) OR (CMAKE_HOST_APPLE AND ARGV_HOST))
    list(APPEND cmake_args
      -DCMAKE_MACOSX_BUNDLE=OFF
    )
  endif()

  list(APPEND cmake_args ${ARGV_ARGS})

  list(APPEND args
    CONFIGURE_COMMAND
      ${CMAKE_COMMAND} ${cmake_args}
    BUILD_COMMAND
      ${CMAKE_COMMAND} --build "${prefix}/src/${target}-build"
    INSTALL_COMMAND
      ${CMAKE_COMMAND} --install "${prefix}/src/${target}-build" --prefix "${prefix}"
  )
endmacro()

macro(configure_meson_port)
  meson_cross_file(cross_file)
  meson_buildtype(buildtype)

  file(GENERATE OUTPUT "${prefix}/src/${target}-build/cross-file.txt" CONTENT "${cross_file}")

  set(meson_args
    "${prefix}/src/${target}"
    "${prefix}/src/${target}-build"
    --buildtype ${buildtype}
    --default-library static
    --prefix "${prefix}"
    --cross-file "${prefix}/src/${target}-build/cross-file.txt"
  )

  list(APPEND meson_args ${ARGV_ARGS})

  if(CMAKE_HOST_WIN32)
    find_program(
      meson
      NAMES meson.cmd meson
      PATHS "C:/Program Files/Meson"
      REQUIRED
    )
  else()
    find_program(
      meson
      NAMES meson
      REQUIRED
    )
  endif()

  list(APPEND args
    CONFIGURE_COMMAND
      ${CMAKE_COMMAND} -E env ${env} ${meson} setup ${meson_args}
    BUILD_COMMAND
      ${CMAKE_COMMAND} -E env ${env} ${meson} compile -C "${prefix}/src/${target}-build"
    INSTALL_COMMAND
      ${CMAKE_COMMAND} -E env ${env} ${meson} install -C "${prefix}/src/${target}-build"
  )
endmacro()

macro(configure_autotools_port)
  if(CMAKE_HOST_WIN32)
    find_path(
      msys2
      NAMES msys2.exe
      PATHS "C:/tools/msys64"
      REQUIRED
    )

    list(APPEND env --modify "PATH=path_list_prepend:${msys2}/usr/bin")

    find_program(
      bash
      NAMES bash
      PATHS "${msys2}/usr/bin"
      REQUIRED
      NO_DEFAULT_PATH
    )

    find_program(
      make
      NAMES make
      PATHS "${msys2}/usr/bin"
      REQUIRED
      NO_DEFAULT_PATH
    )

    list(TRANSFORM env REPLACE "path_list_(append|prepend):([A-Z]):" "path_list_\\1:/\\2")
  else()
    find_program(
      bash
      NAMES bash
      REQUIRED
    )

    find_program(
      make
      NAMES gmake make
      REQUIRED
    )
  endif()

  if(ARGV_ENTRYPOINT)
    set(configure_script "${ARGV_ENTRYPOINT}")

    string(REPLACE "<SOURCE_DIR>" "${prefix}/src/${target}" configure_script "${configure_script}")
    string(REPLACE "<BINARY_DIR>" "${prefix}/src/${target}-build" configure_script "${configure_script}")
  else()
    set(configure_script "${prefix}/src/${target}/configure")
  endif()

  if(CMAKE_HOST_WIN32)
    string(REGEX REPLACE "^([A-Z]):" "/\\1" configure_script "${configure_script}")
  endif()

  set(configure_prefix "${prefix}")

  if(CMAKE_HOST_WIN32)
    string(REGEX REPLACE "^([A-Z]):" "/\\1" configure_prefix "${configure_prefix}")
  endif()

  set(configure_args "--prefix=${configure_prefix}" ${ARGV_ARGS})

  list(APPEND args CONFIGURE_COMMAND)

  if(NOT ARGV_ENTRYPOINT)
    list(APPEND args
      ${CMAKE_COMMAND} "-DWORKING_DIRECTORY=${prefix}/src/${target}" -P "${ports_module_dir}/autoreconf.cmake"
      COMMAND
    )
  endif()

  list(APPEND args
      ${CMAKE_COMMAND} -E env ${env} ${bash} ${configure_script} ${configure_args}
    BUILD_COMMAND
      ${CMAKE_COMMAND} -E env ${env} ${make} --jobs ${jobs}
    INSTALL_COMMAND
      ${CMAKE_COMMAND} -E env ${env} ${make} --jobs ${jobs} install
  )
endmacro()

macro(configure_zig_port)
  zig_target(zig_target)
  zig_optimize(zig_optimize)

  set(zig_args
    --prefix "${prefix}"
    --build-file "${prefix}/src/${target}/build.zig"
    --cache-dir "${prefix}/src/${target}-build"
    -Dtarget=${zig_target}
    -Doptimize=${zig_optimize}
  )

  if(APPLE)
    list(APPEND zig_args
      --sysroot "${CMAKE_OSX_SYSROOT}"
      --search-prefix "${CMAKE_OSX_SYSROOT}/usr"
    )
  endif()

  if(ANDROID)
    list(APPEND zig_args
      --sysroot "${CMAKE_SYSROOT}"
      --search-prefix "${CMAKE_SYSROOT}/usr"
    )
  endif()

  list(APPEND zig_args ${ARGV_ARGS})

  if(CMAKE_HOST_WIN32)
    find_program(
      zig
      NAMES zig.cmd zig
      REQUIRED
    )
  else()
    find_program(
      zig
      NAMES zig
      REQUIRED
    )
  endif()

  list(APPEND args
    CONFIGURE_COMMAND ${zig} version
    BUILD_COMMAND ${zig} build ${zig_args}
    INSTALL_COMMAND ${zig} zen
  )
endmacro()

function(declare_port specifier result)
  include(ExternalProject)

  set(option_keywords
    CMAKE
    MESON
    AUTOTOOLS
    ZIG
    IMMEDIATE
    HOST
  )

  set(one_value_keywords
    ENTRYPOINT
    SUBMODULES
  )

  set(multi_value_keywords
    ARGS
    BYPRODUCTS
    DEPENDS
    PATCHES
    WRAPS
    OVERLAY
    ENV
  )

  cmake_parse_arguments(
    PARSE_ARGV 1 ARGV "${option_keywords}" "${one_value_keywords}" "${multi_value_keywords}"
  )

  parse_fetch_specifier(${specifier} target args)

  if(ARGV_HOST)
    if(ARGV_MESON OR ARGV_AUTOTOOLS OR ARGV_ZIG)
      message(FATAL_ERROR "Port '${result}' is a HOST port, which only CMake ports can be")
    endif()

    # The same project can also be a port for the target.
    string(APPEND target "-host")
  endif()

  # Keep the timestamps an archive was released with. CMP0135 stamps extracted
  # files with the time of extraction instead, which leaves their order down to
  # the order they were written: a release tarball that ships generated sources
  # alongside the data they came from then looks stale to make, and it reaches
  # for the tools that generated them. The hazard that policy guards against
  # does not arise here, as a port is named after a digest of its specifier and
  # so a different archive is a different port.
  if("URL" IN_LIST args)
    list(APPEND args DOWNLOAD_EXTRACT_TIMESTAMP TRUE)
  endif()

  # An empty GIT_SUBMODULES is dropped when this list is expanded into
  # ExternalProject_Add, so the submodules are switched off through the clone's
  # own config instead.
  if(DEFINED ARGV_SUBMODULES AND NOT ARGV_SUBMODULES)
    list(APPEND args GIT_CONFIG submodule.active=none)
  endif()

  # The project of an IMMEDIATE port declares it on behalf of the project that
  # called declare_port(), so it resolves paths as that project would.
  if(DEFINED ports_binary_dir)
    set(binary_dir "${ports_binary_dir}")
    set(list_dir "${ports_list_dir}")
  else()
    set(binary_dir "${CMAKE_CURRENT_BINARY_DIR}")
    set(list_dir "${CMAKE_CURRENT_LIST_DIR}")
  endif()

  set(prefix "${binary_dir}/_ports/${target}")

  set(${result} ${target} PARENT_SCOPE)

  set(${result}_PREFIX "${prefix}" CACHE INTERNAL "The prefix of the ${result} port")
  set(${result}_SOURCE_DIR "${prefix}/src/${target}" CACHE INTERNAL "The source directory of the ${result} port")
  set(${result}_BINARY_DIR "${prefix}/src/${target}-build" CACHE INTERNAL "The binary directory of the ${result} port")
  set(${result}_STAMP_DIR "${prefix}/src/${target}-stamp" CACHE INTERNAL "The timestamp directory of the ${result} port")
  set(${result}_FEATURES "${features}" CACHE INTERNAL "The list of features of the ${result} port")

  if(ARGV_IMMEDIATE)
    # Read one at a time, as expanding ARGN would split an argument that holds
    # a list.
    set(port_args)

    if(ARGC GREATER 2)
      math(EXPR last "${ARGC} - 1")

      foreach(i RANGE 2 ${last})
        if(NOT ARGV${i} STREQUAL "IMMEDIATE")
          string(REPLACE ";" "\\;" arg "${ARGV${i}}")

          list(APPEND port_args "${arg}")
        endif()
      endforeach()
    endif()

    declare_immediate_port()

    return()
  endif()

  list(TRANSFORM ARGV_BYPRODUCTS PREPEND "${prefix}/")

  list(TRANSFORM ARGV_PATCHES PREPEND "${list_dir}/")

  list(JOIN ARGV_PATCHES "$<SEMICOLON>" patches)

  list(TRANSFORM ARGV_WRAPS PREPEND "${list_dir}/")

  list(JOIN ARGV_WRAPS "$<SEMICOLON>" wraps)

  list(TRANSFORM ARGV_OVERLAY PREPEND "${list_dir}/")

  list(JOIN ARGV_OVERLAY "$<SEMICOLON>" overlay)

  set(env ${ARGV_ENV})

  # An argument can hold a list, which would otherwise be split into several
  # arguments on the way to the command that configures the port.
  set(list_separator "<ports-list-separator>")

  set(port_args)

  foreach(arg IN LISTS ARGV_ARGS)
    string(REPLACE ";" "${list_separator}" arg "${arg}")

    list(APPEND port_args "${arg}")
  endforeach()

  set(ARGV_ARGS ${port_args})

  if(ARGV_MESON)
    configure_meson_port()
  elseif(ARGV_AUTOTOOLS)
    configure_autotools_port()
  elseif(ARGV_ZIG)
    configure_zig_port()
  else()
    configure_cmake_port()
  endif()

  # With verbose logging, the output of each step goes to the terminal as it
  # happens instead of to a log file.
  cmake_language(GET_MESSAGE_LOG_LEVEL log_level)

  if(log_level MATCHES "^(VERBOSE|DEBUG|TRACE)$")
    set(log OFF)
  else()
    set(log ON)
  endif()

  if(log)
    set(terminal OFF)
  else()
    set(terminal ON)
  endif()

  ExternalProject_Add(
    ${target}
    ${args}
    PREFIX "${prefix}"
    LIST_SEPARATOR "${list_separator}"
    PATCH_COMMAND ${CMAKE_COMMAND} -DPATCHES=${patches} -P "${ports_module_dir}/patch.cmake"
    STEP_TARGETS install
    INSTALL_BYPRODUCTS ${ARGV_BYPRODUCTS}
    DEPENDS ${ARGV_DEPENDS}
    UPDATE_DISCONNECTED ON
    LOG_DOWNLOAD ${log}
    LOG_UPDATE ${log}
    LOG_CONFIGURE ${log}
    LOG_BUILD ${log}
    LOG_INSTALL ${log}
    LOG_MERGED_STDOUTERR ON
    LOG_OUTPUT_ON_FAILURE ON
    USES_TERMINAL_DOWNLOAD ${terminal}
    USES_TERMINAL_UPDATE ${terminal}
    USES_TERMINAL_CONFIGURE ${terminal}
    USES_TERMINAL_BUILD ${terminal}
    USES_TERMINAL_INSTALL ${terminal}
  )

  if(ARGV_WRAPS)
    ExternalProject_Add_Step(
      ${target}
      wraps
      COMMAND ${CMAKE_COMMAND} -DFILES=${wraps} "-DDESTINATION=${prefix}/src/${target}/subprojects" -P "${ports_module_dir}/copy.cmake"
      DEPENDEES patch_disconnected
      DEPENDERS configure
    )
  endif()

  if(ARGV_OVERLAY)
    ExternalProject_Add_Step(
      ${target}
      overlay
      COMMAND ${CMAKE_COMMAND} -DFILES=${overlay} "-DDESTINATION=${prefix}/src/${target}" -P "${ports_module_dir}/copy.cmake"
      DEPENDEES patch_disconnected
      DEPENDERS configure
      DEPENDS ${ARGV_OVERLAY}
    )
  endif()

  ExternalProject_Add_Step(
    ${target}
    fixup
    COMMAND ${CMAKE_COMMAND} -P "${ports_module_dir}/fixup.cmake"
    WORKING_DIRECTORY "${prefix}"
    ALWAYS TRUE
  )

  ExternalProject_Add_StepDependencies(
    ${target}
    fixup
    ${target}-install
  )
endfunction()

# Builds the port while the calling project is configured, by declaring it in a
# project of its own at the same prefix and building that. Its install is then
# there for find_package() and the like. The project is built again on every
# configure, which does nothing once the port is up to date.
macro(declare_immediate_port)
  get_property(immediate GLOBAL PROPERTY ports_immediate_targets)

  foreach(dependency IN LISTS ARGV_DEPENDS)
    if(NOT dependency IN_LIST immediate)
      message(FATAL_ERROR "Port '${result}' is IMMEDIATE, so it can only depend on other IMMEDIATE ports, not '${dependency}'")
    endif()
  endforeach()

  set(port_dir "${prefix}/immediate")

  set(port_project "cmake_minimum_required(VERSION 3.25)\n\n")

  string(APPEND port_project "find_package(cmake-ports REQUIRED PATHS [==[${ports_module_dir}]==] NO_DEFAULT_PATH)\n\n")

  get_property(languages GLOBAL PROPERTY ENABLED_LANGUAGES)

  if(NOT languages)
    set(languages NONE)
  endif()

  list(JOIN languages " " languages)

  string(APPEND port_project "project(port ${languages})\n\n")

  string(APPEND port_project "set(ports_binary_dir [==[${binary_dir}]==])\n")
  string(APPEND port_project "set(ports_list_dir [==[${list_dir}]==])\n")
  string(APPEND port_project "set(features [==[${features}]==])\n\n")

  # The dependencies are built already, so they only have to exist as targets.
  foreach(dependency IN LISTS ARGV_DEPENDS)
    string(APPEND port_project "add_custom_target([==[${dependency}]==])\n")
  endforeach()

  string(APPEND port_project "\ndeclare_port(\n  [==[${specifier}]==]\n  ${result}\n")

  foreach(arg IN LISTS port_args)
    string(APPEND port_project "  [==[${arg}]==]\n")
  endforeach()

  string(APPEND port_project ")\n")

  # Left alone when unchanged, so that the project isn't configured again.
  file(WRITE "${port_dir}/CMakeLists.txt.new" "${port_project}")
  file(COPY_FILE "${port_dir}/CMakeLists.txt.new" "${port_dir}/CMakeLists.txt" ONLY_IF_DIFFERENT)
  file(REMOVE "${port_dir}/CMakeLists.txt.new")

  cmake_language(GET_MESSAGE_LOG_LEVEL log_level)

  set(port_configure_args
    -S "${port_dir}"
    -B "${port_dir}/build"
    -G ${CMAKE_GENERATOR}
    -DCMAKE_BUILD_TYPE=${CMAKE_BUILD_TYPE}
    -DCMAKE_MESSAGE_LOG_LEVEL=${log_level}
    "-DCMAKE_TOOLCHAIN_FILE=${CMAKE_TOOLCHAIN_FILE}"
    "-DCMAKE_MAKE_PROGRAM=${CMAKE_MAKE_PROGRAM}"
    "-Dcmake-fetch_DIR=${cmake-fetch_DIR}"
    "-Dcmake-meson_DIR=${cmake-meson_DIR}"
    "-Dcmake-zig_DIR=${cmake-zig_DIR}"
  )

  if(CMAKE_HOST_TOOLCHAIN_FILE)
    list(APPEND port_configure_args "-DCMAKE_HOST_TOOLCHAIN_FILE=${CMAKE_HOST_TOOLCHAIN_FILE}")
  endif()

  if(CMAKE_GENERATOR_PLATFORM)
    list(APPEND port_configure_args -A ${CMAKE_GENERATOR_PLATFORM})
  endif()

  if(CMAKE_GENERATOR_TOOLSET)
    list(APPEND port_configure_args -T ${CMAKE_GENERATOR_TOOLSET})
  endif()

  if(ANDROID)
    if(DEFINED ANDROID_PLATFORM)
      list(APPEND port_configure_args -DANDROID_PLATFORM=${ANDROID_PLATFORM})
    endif()

    if(DEFINED ANDROID_STL)
      list(APPEND port_configure_args -DANDROID_STL=${ANDROID_STL})
    endif()
  endif()

  if(APPLE AND CMAKE_OSX_DEPLOYMENT_TARGET)
    list(APPEND port_configure_args -DCMAKE_OSX_DEPLOYMENT_TARGET=${CMAKE_OSX_DEPLOYMENT_TARGET})
  endif()

  message(STATUS "Building port ${result}")

  execute_process(
    COMMAND ${CMAKE_COMMAND} ${port_configure_args}
    OUTPUT_VARIABLE port_output
    ERROR_VARIABLE port_output
    RESULT_VARIABLE port_status
  )

  if(NOT port_status EQUAL 0)
    message(FATAL_ERROR "Port '${result}' could not be configured:\n${port_output}")
  endif()

  # The output of the build is shown as it happens, so that the progress of a
  # long build can be followed.
  execute_process(
    COMMAND ${CMAKE_COMMAND} --build "${port_dir}/build"
    RESULT_VARIABLE port_status
  )

  if(NOT port_status EQUAL 0)
    message(FATAL_ERROR "Port '${result}' could not be built")
  endif()

  set(port_inputs ${ARGV_PATCHES} ${ARGV_WRAPS} ${ARGV_OVERLAY})

  list(TRANSFORM port_inputs PREPEND "${list_dir}/")

  set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS ${port_inputs})

  add_custom_target(${target})

  set_property(GLOBAL APPEND PROPERTY ports_immediate_targets ${target})
endmacro()

function(find_port name)
  set(multi_value_keywords
    FEATURES
  )

  cmake_parse_arguments(
    PARSE_ARGV 1 ARGV "" "" "${multi_value_keywords}"
  )

  set(features ${ARGV_FEATURES})

  include("${CMAKE_CURRENT_SOURCE_DIR}/cmake/ports/${name}/port.cmake")

  if(name MATCHES "^lib(.+)")
    set(name "${CMAKE_MATCH_1}")
  endif()

  foreach(feature IN LISTS features)
    if(NOT feature IN_LIST ${name}_FEATURES)
      message(FATAL_ERROR "Feature '${feature}' is not enabled for port '${name}'")
    endif()
  endforeach()
endfunction()
