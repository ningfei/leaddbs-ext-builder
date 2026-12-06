cmake_minimum_required(VERSION 3.21)
project(dsi_cuda LANGUAGES CUDA CXX C)

if(NOT DSI_SRC)
    message(FATAL_ERROR "DSI_SRC must point to the DSI-Studio source root")
endif()

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CUDA_STANDARD 17)
set(CMAKE_CUDA_STANDARD_REQUIRED ON)
set(CMAKE_POSITION_INDEPENDENT_CODE ON)

if(NOT DEFINED CMAKE_CUDA_ARCHITECTURES OR CMAKE_CUDA_ARCHITECTURES STREQUAL "")
    set(CMAKE_CUDA_ARCHITECTURES "60;61;70;75;80;86;89;90-real;90-virtual" CACHE STRING "CUDA architectures" FORCE)
endif()

find_package(CUDAToolkit REQUIRED)

file(GLOB DSI_CUDA_SRCS CONFIGURE_DEPENDS "${DSI_SRC}/cuda/*.cu")
list(SORT DSI_CUDA_SRCS)

add_library(dsi_cuda STATIC ${DSI_CUDA_SRCS})
set_property(TARGET dsi_cuda PROPERTY CUDA_RUNTIME_LIBRARY Static)

target_compile_definitions(dsi_cuda PUBLIC TIPL_USE_CUDA QT6_PATCH)
target_include_directories(dsi_cuda PUBLIC
    "${DSI_SRC}/libs"
    "${DSI_SRC}/libs/dsi"
    "${DSI_SRC}/libs/tracking"
    "${DSI_SRC}/libs/mapping"
    "${DSI_SRC}/dicom"
    "${DSI_SRC}"
    "${DSI_SRC}/TIPL"
)

target_compile_options(dsi_cuda PRIVATE
    $<$<COMPILE_LANGUAGE:CUDA>:--extended-lambda>
    $<$<COMPILE_LANGUAGE:CUDA>:-allow-unsupported-compiler>
)
if(MSVC)
    target_compile_options(dsi_cuda PRIVATE
        $<$<COMPILE_LANGUAGE:CUDA>:-Xcompiler=/utf-8,/Zc:__cplusplus,/bigobj>
    )
endif()

target_link_libraries(dsi_cuda PUBLIC CUDA::cudart_static)
