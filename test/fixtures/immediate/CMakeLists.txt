cmake_minimum_required(VERSION 3.25)

find_package(cmake-ports REQUIRED PATHS node_modules/cmake-ports)

include("${CMAKE_CURRENT_LIST_DIR}/../bundle.cmake")

project(immediate_fixture NONE)

create_bundle("${CMAKE_CURRENT_LIST_DIR}/dep" "${CMAKE_CURRENT_BINARY_DIR}/dep.bundle")

find_port(dep FEATURES greeting)

file(READ "${dep_PREFIX}/share/greeting.txt" greeting)

file(WRITE "${CMAKE_CURRENT_BINARY_DIR}/configured.txt" "${greeting}")
