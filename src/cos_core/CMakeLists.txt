cmake_minimum_required(VERSION 3.22)
project(cos_core VERSION 0.1.0 LANGUAGES CXX)

if(NOT CMAKE_BUILD_TYPE)
  set(CMAKE_BUILD_TYPE Release)
endif()

add_library(cos_core SHARED
  src/engine.cpp
  src/cpu_backend.cpp)
target_compile_features(cos_core PUBLIC cxx_std_17)
target_compile_options(cos_core PRIVATE
  $<$<COMPILE_LANGUAGE:CXX>:-Wall;-Wextra>)
target_include_directories(cos_core PUBLIC
  $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/include>
  $<INSTALL_INTERFACE:include>)
set_target_properties(cos_core PROPERTIES EXPORT_NAME core)

include(CheckLanguage)
check_language(CUDA)
if(CMAKE_CUDA_COMPILER)
  set(CMAKE_CUDA_RUNTIME_LIBRARY Shared)
  enable_language(CUDA)
  target_sources(cos_core PRIVATE src/cuda_backend.cu)
  target_compile_definitions(cos_core PRIVATE COS_HAS_CUDA)
else()
  message(STATUS "CUDA not found, building CPU backend only")
endif()

install(TARGETS cos_core EXPORT cos_coreTargets
  LIBRARY DESTINATION lib
  ARCHIVE DESTINATION lib
  RUNTIME DESTINATION bin)
install(DIRECTORY include/ DESTINATION include)
install(FILES package.xml DESTINATION share/cos_core)
install(EXPORT cos_coreTargets
  FILE cos_coreConfig.cmake
  NAMESPACE cos::
  DESTINATION lib/cmake/cos_core)
