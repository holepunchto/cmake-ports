if("greeting" IN_LIST features)
  set(args -DDEP_GREETING=hello)
endif()

declare_port(
  "git:${CMAKE_CURRENT_BINARY_DIR}/dep.bundle@1.0.0"
  dep
  CMAKE
  IMMEDIATE
  ARGS ${args}
)
