cmake_minimum_required(VERSION 3.22)
project(cos_core VERSION 0.1.0 LANGUAGES CXX)

if(NOT CMAKE_BUILD_TYPE)
  set(CMAKE_BUILD_TYPE Release)
endif()

include(CheckLanguage)
check_language(CUDA)
if(CMAKE_CUDA_COMPILER)
  set(COS_CORE_HAS_CUDA TRUE)
  set(CMAKE_CUDA_RUNTIME_LIBRARY Shared)
  enable_language(CUDA)
  find_package(CUDAToolkit REQUIRED)
  find_package(Threads REQUIRED)

  add_library(cos_core SHARED
    src/blurKernel.cu
    src/frameStream.cu
    src/blurPipeline.cu
    src/blurWorker.cu)
  target_compile_features(cos_core PUBLIC cxx_std_17)
  target_include_directories(cos_core PUBLIC
    $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/include>
    $<INSTALL_INTERFACE:include>)
  set_target_properties(cos_core PROPERTIES
    EXPORT_NAME core
    CUDA_STANDARD 20
    CUDA_STANDARD_REQUIRED ON)
  target_link_libraries(cos_core PUBLIC CUDA::cudart Threads::Threads)

  install(TARGETS cos_core EXPORT cos_coreTargets
    LIBRARY DESTINATION lib
    ARCHIVE DESTINATION lib
    RUNTIME DESTINATION bin)
  install(DIRECTORY include/ DESTINATION include)
  install(EXPORT cos_coreTargets
    FILE cos_coreTargets.cmake
    NAMESPACE cos::
    DESTINATION lib/cmake/cos_core)
else()
  set(COS_CORE_HAS_CUDA FALSE)
  message(STATUS "CUDA not found, skipping cos_core library")
endif()

configure_file(cos_coreConfig.cmake.in cos_coreConfig.cmake @ONLY)
install(FILES ${CMAKE_CURRENT_BINARY_DIR}/cos_coreConfig.cmake
  DESTINATION lib/cmake/cos_core)
install(FILES package.xml DESTINATION share/cos_core)
