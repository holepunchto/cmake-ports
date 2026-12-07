declare_port(
  "git:${CMAKE_CURRENT_BINARY_DIR}/dep.bundle@1.0.0"
  dep
  AUTOTOOLS
  ENTRYPOINT "<SOURCE_DIR>/configure.sh"
  ARGS --greeting=hello
)
