cmake_minimum_required(VERSION 3.25)

project(dep NONE)

file(WRITE "${PROJECT_BINARY_DIR}/greeting.txt" "${DEP_GREETING}")

install(FILES "${PROJECT_BINARY_DIR}/greeting.txt" DESTINATION share)
