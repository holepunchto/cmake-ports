cmake_minimum_required(VERSION 3.25)

project(dep NONE)

install(FILES subprojects/dep.wrap DESTINATION share)
