cmake_minimum_required(VERSION 3.22)
project(cos_minimal LANGUAGES CXX)

find_package(cos_core REQUIRED)

add_executable(minimal main.cpp)
target_link_libraries(minimal PRIVATE cos::core)
