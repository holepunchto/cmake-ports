cmake_minimum_required(VERSION 3.25)

project(dep NONE)

file(WRITE "${PROJECT_BINARY_DIR}/target.txt" "${CMAKE_OSX_DEPLOYMENT_TARGET}")

install(FILES "${PROJECT_BINARY_DIR}/target.txt" DESTINATION share)
