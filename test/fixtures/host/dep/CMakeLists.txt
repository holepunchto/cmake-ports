cmake_minimum_required(VERSION 3.25)

project(dep NONE)

if(CMAKE_CROSSCOMPILING)
  set(build target)
else()
  set(build host)
endif()

list(LENGTH DEP_LIST length)

file(WRITE "${PROJECT_BINARY_DIR}/build.txt" "${build}")
file(WRITE "${PROJECT_BINARY_DIR}/list.txt" "${length}")
file(WRITE "${PROJECT_BINARY_DIR}/toolchain.txt" "${DEP_TOOLCHAIN}")

install(FILES "${PROJECT_BINARY_DIR}/build.txt" "${PROJECT_BINARY_DIR}/list.txt" "${PROJECT_BINARY_DIR}/toolchain.txt" DESTINATION share)
