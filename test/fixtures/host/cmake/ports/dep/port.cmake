set(list a b c)

declare_port(
  "git:${CMAKE_CURRENT_BINARY_DIR}/dep.bundle@1.0.0"
  dep
  CMAKE
  IMMEDIATE
  ARGS "-DDEP_LIST=${list}"
)
