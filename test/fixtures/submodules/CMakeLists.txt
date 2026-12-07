cmake_minimum_required(VERSION 3.25)

find_package(cmake-ports REQUIRED PATHS node_modules/cmake-ports)

project(submodules_fixture NONE)

declare_port(
  "github:example/with-submodules#main"
  with_submodules
  CMAKE
)

declare_port(
  "github:example/without-submodules#main"
  without_submodules
  CMAKE
  SUBMODULES OFF
)
