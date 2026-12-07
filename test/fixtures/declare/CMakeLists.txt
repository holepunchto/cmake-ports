# Declares git-backed ports so the generated clone scripts and steps can be
# compared: one that opts out of submodules, one that leaves the default alone,
# one that overlays a file onto its source, and one that adds a Meson wrap.
#
# Only configured, never built, so nothing is ever fetched.

cmake_minimum_required(VERSION 3.25)

project(declare_port_fixture NONE)

find_package(cmake-ports REQUIRED PATHS "${CMAKE_CURRENT_LIST_DIR}/../../..")

declare_port(
  "github:example/without-submodules#main"
  without_submodules
  CMAKE
  SUBMODULES OFF
)

declare_port(
  "github:example/with-submodules#main"
  with_submodules
  CMAKE
)

declare_port(
  "github:example/with-overlay#main"
  with_overlay
  CMAKE
  OVERLAY overlay.txt
)

declare_port(
  "github:example/with-wrap#main"
  with_wrap
  CMAKE
  WRAPS overlay.txt
)
