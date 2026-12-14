cmake_minimum_required(VERSION 3.25)

find_package(cmake-ports REQUIRED PATHS node_modules/cmake-ports)

include("${CMAKE_CURRENT_LIST_DIR}/../bundle.cmake")

project(deployment_target_fixture NONE)

create_bundle("${CMAKE_CURRENT_LIST_DIR}/dep" "${CMAKE_CURRENT_BINARY_DIR}/dep.bundle")
create_bundle("${CMAKE_CURRENT_LIST_DIR}/dep" "${CMAKE_CURRENT_BINARY_DIR}/dep-immediate.bundle")

find_port(dep)
find_port(dep-immediate)
