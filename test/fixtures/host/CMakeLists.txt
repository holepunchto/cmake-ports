cmake_minimum_required(VERSION 3.25)

find_package(cmake-ports REQUIRED PATHS node_modules/cmake-ports)

include("${CMAKE_CURRENT_LIST_DIR}/../bundle.cmake")

project(host_fixture NONE)

set(CMAKE_HOST_TOOLCHAIN_FILE "${CMAKE_CURRENT_LIST_DIR}/host.cmake")

create_bundle("${CMAKE_CURRENT_LIST_DIR}/dep" "${CMAKE_CURRENT_BINARY_DIR}/dep.bundle")

find_port(dep)
find_port(dep-host)

foreach(port dep dep_host)
  foreach(file build list toolchain)
    file(READ "${${port}_PREFIX}/share/${file}.txt" content)
    file(WRITE "${CMAKE_CURRENT_BINARY_DIR}/${port}-${file}.txt" "${content}")
  endforeach()
endforeach()
