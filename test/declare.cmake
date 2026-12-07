# Asserts what `declare_port` hands to ExternalProject, by configuring a fixture
# project and reading the clone script ExternalProject generates from it.
#
# The fixture is only configured, never built, so nothing is fetched. This is the
# one path that cannot be checked in script mode: `declare_port` ends in
# ExternalProject_Add, which needs a project.

set(root "${CMAKE_CURRENT_LIST_DIR}/..")
set(build "${root}/build/test/declare")

file(REMOVE_RECURSE "${build}")

execute_process(
  COMMAND ${CMAKE_COMMAND}
    -S "${CMAKE_CURRENT_LIST_DIR}/fixtures/declare"
    -B "${build}"
    -D "CMAKE_PREFIX_PATH=${root}/node_modules"
  RESULT_VARIABLE result
  OUTPUT_VARIABLE output
  ERROR_VARIABLE output
)

if(NOT result EQUAL 0)
  message(SEND_ERROR "configuring the declare_port fixture failed:\n${output}")
  return()
endif()

file(GLOB_RECURSE clone_scripts "${build}/_ports/*-gitclone.cmake")

if(NOT clone_scripts)
  message(SEND_ERROR "expected ExternalProject to generate clone scripts under ${build}/_ports")
  return()
endif()

# SUBMODULES OFF reaches the clone as config on the clone itself, since an empty
# GIT_SUBMODULES is dropped when the argument list is expanded.
foreach(script IN LISTS clone_scripts)
  file(READ "${script}" contents)

  if(script MATCHES "without-submodules")
    if(NOT contents MATCHES "submodule\\.active=none")
      message(SEND_ERROR "SUBMODULES OFF\n  expected submodule.active=none in ${script}")
    endif()
  else()
    if(contents MATCHES "submodule\\.active=none")
      message(SEND_ERROR "SUBMODULES left default\n  expected no submodule.active=none in ${script}")
    endif()
  endif()
endforeach()

file(GLOB_RECURSE makefiles "${build}/CMakeFiles/*/build.make")

set(rules)

foreach(makefile IN LISTS makefiles)
  file(READ "${makefile}" contents)

  string(APPEND rules "${contents}")
endforeach()

# Steps that copy files into the source must follow the patch step that
# configure itself follows. The connected patch step depends on the update step,
# which always runs, so depending on it would rebuild the port every time.
set(ports overlay wrap)
set(steps overlay wraps)

foreach(port step IN ZIP_LISTS ports steps)
  set(stamp "github\\+example\\+with-${port}-stamp/github\\+example\\+with-${port}")

  if(NOT rules MATCHES "${stamp}-${step}: [^\n]*${stamp}-patch_disconnected\n")
    message(SEND_ERROR "${step}\n  expected the ${step} step to depend on the disconnected patch step")
  endif()

  if(rules MATCHES "${stamp}-${step}: [^\n]*${stamp}-patch\n")
    message(SEND_ERROR "${step}\n  expected the ${step} step not to depend on the connected patch step")
  endif()
endforeach()

# OVERLAY copies its files into the root of the fetched source between the
# patch and configure steps, and runs again when one of them changes.
set(stamp "github\\+example\\+with-overlay-stamp/github\\+example\\+with-overlay")

if(NOT rules MATCHES "${stamp}-overlay: [^\n]*/fixtures/declare/overlay\\.txt")
  message(SEND_ERROR "OVERLAY\n  expected the overlay step to depend on overlay.txt")
endif()

if(NOT rules MATCHES "-DFILES=[^\n]*/overlay\\.txt -DDESTINATION=[^\n]*/src/github\\+example\\+with-overlay -P [^\n]*/copy\\.cmake")
  message(SEND_ERROR "OVERLAY\n  expected the overlay step to copy overlay.txt into the source")
endif()

if(NOT rules MATCHES "${stamp}-configure: [^\n]*${stamp}-overlay")
  message(SEND_ERROR "OVERLAY\n  expected the configure step to depend on the overlay step")
endif()

message(STATUS "declare: ok")
