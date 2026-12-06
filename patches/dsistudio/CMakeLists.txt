cmake_minimum_required(VERSION 3.21)
project(DSI_Studio VERSION "2026.07.25" LANGUAGES CXX C)

option(ENABLE_CUDA "Enable CUDA GPU acceleration" OFF)

if(APPLE)
    add_compile_options(
        $<$<COMPILE_LANGUAGE:CXX>:-Wno-deprecated-declarations>
        $<$<COMPILE_LANGUAGE:CXX>:-Wno-return-stack-address>
        $<$<COMPILE_LANGUAGE:CXX>:-Wno-c++20-extensions>
    )
elseif(UNIX)
    add_compile_options($<$<COMPILE_LANGUAGE:CXX>:-Wno-init-list-lifetime>)
    add_link_options(
        $<$<LINK_LANGUAGE:CXX>:-static-libgcc>
        $<$<LINK_LANGUAGE:CXX>:-static-libstdc++>
        $<$<LINK_LANGUAGE:CXX>:-Wl,--as-needed>
    )
elseif(MSVC)
    add_compile_options(
        $<$<COMPILE_LANGUAGE:CXX>:/wd4244>
        $<$<COMPILE_LANGUAGE:CXX>:/wd4267>
        $<$<COMPILE_LANGUAGE:CXX>:/wd4804>
        $<$<COMPILE_LANGUAGE:CXX>:/utf-8>
        $<$<COMPILE_LANGUAGE:CXX>:/bigobj>
    )
endif()

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)
set(CMAKE_AUTORCC ON)
set(CMAKE_AUTOUIC ON)

set(TIPL_DIR "${CMAKE_SOURCE_DIR}/TIPL" CACHE PATH "Path to TIPL directory")
set(MATIO_INCLUDE_DIR "" CACHE PATH "Path to MATIO include directory")
set(MATIO_LIBRARY "" CACHE FILEPATH "Path to MATIO static library")
set(HDF5_LIBRARY "" CACHE FILEPATH "Path to HDF5 static library")
set(SZIP_LIBRARY "" CACHE FILEPATH "Path to SZIP/libaec static library")
set(PREBUILT_CUDA_LIB "" CACHE FILEPATH "Optional prebuilt static library for cuda/*.cu")

if(NOT MATIO_LIBRARY)
    message(FATAL_ERROR "MATIO_LIBRARY path must be specified")
endif()
if(NOT HDF5_LIBRARY)
    message(FATAL_ERROR "HDF5_LIBRARY path must be specified")
endif()
if(NOT SZIP_LIBRARY)
    message(FATAL_ERROR "SZIP_LIBRARY path must be specified")
endif()

if(NOT MATIO_INCLUDE_DIR)
    get_filename_component(_matio_lib_dir "${MATIO_LIBRARY}" DIRECTORY)
    get_filename_component(_matio_prefix "${_matio_lib_dir}" DIRECTORY)
    if(EXISTS "${_matio_prefix}/include/matio.h")
        set(MATIO_INCLUDE_DIR "${_matio_prefix}/include")
    else()
        message(FATAL_ERROR "MATIO_INCLUDE_DIR not specified and matio.h not found near MATIO_LIBRARY")
    endif()
endif()

set(ZLIB_USE_STATIC_LIBS ON)
find_package(Threads REQUIRED)
find_package(ZLIB REQUIRED)
find_package(OpenGL REQUIRED)

# Pre-define WrapOpenGL::WrapOpenGL on macOS without legacy Carbon AGL.framework (removed in Xcode 26+ SDKs)
if(APPLE AND NOT TARGET WrapOpenGL::WrapOpenGL)
    add_library(WrapOpenGL::WrapOpenGL INTERFACE IMPORTED)
    target_link_libraries(WrapOpenGL::WrapOpenGL INTERFACE "-framework OpenGL")
endif()

find_package(Qt6 COMPONENTS Core Gui OpenGL OpenGLWidgets Charts Network Widgets Svg REQUIRED)

if(ENABLE_CUDA)
    if(PREBUILT_CUDA_LIB)
        find_package(CUDAToolkit REQUIRED)
    else()
        if(NOT DEFINED CMAKE_CUDA_ARCHITECTURES OR CMAKE_CUDA_ARCHITECTURES STREQUAL "")
            set(CMAKE_CUDA_ARCHITECTURES "60;61;70;75;80;86;89;90-real;90-virtual" CACHE STRING "CUDA architectures" FORCE)
        endif()
        enable_language(CUDA)
        find_package(CUDAToolkit REQUIRED)
        set(CMAKE_CUDA_STANDARD 17)
        set(CMAKE_CUDA_STANDARD_REQUIRED ON)
    endif()
endif()

set(CMAKE_AUTOUIC_SEARCH_PATHS
    ${CMAKE_SOURCE_DIR}
    ${CMAKE_SOURCE_DIR}/tracking
    ${CMAKE_SOURCE_DIR}/reconstruction
    ${CMAKE_SOURCE_DIR}/dicom
    ${CMAKE_SOURCE_DIR}/connectometry
)

# Automatically collect source, header, UI, and resource files from the upstream tree
# while excluding embedded subtrees (TIPL/, cuda/, icons/, other/, build*/, hidden dirs).
set(_DSI_EXCLUDE_REGEX "^(\\.|TIPL/|cuda/|icons/|other/|build)")

macro(_dsi_collect out_var)
    file(GLOB_RECURSE _raw RELATIVE "${CMAKE_SOURCE_DIR}" CONFIGURE_DEPENDS ${ARGN})
    set(_filtered "")
    foreach(_f IN LISTS _raw)
        if(NOT _f MATCHES "${_DSI_EXCLUDE_REGEX}")
            list(APPEND _filtered "${CMAKE_SOURCE_DIR}/${_f}")
        endif()
    endforeach()
    list(SORT _filtered)
    set(${out_var} ${_filtered})
endmacro()

_dsi_collect(DSI_STUDIO_SOURCES   "*.cpp")
_dsi_collect(DSI_STUDIO_HEADERS   "*.h" "*.hpp")
_dsi_collect(DSI_STUDIO_FORMS     "*.ui")
_dsi_collect(DSI_STUDIO_RESOURCES "*.qrc")

if(WIN32)
    set(DSI_STUDIO_EXEC WIN32 "${CMAKE_SOURCE_DIR}/dsi_studio.rc")
elseif(APPLE)
    set(DSI_STUDIO_EXEC MACOSX_BUNDLE)
endif()

if(ENABLE_CUDA AND NOT PREBUILT_CUDA_LIB)
    file(GLOB DSI_STUDIO_CUDA CONFIGURE_DEPENDS "${CMAKE_SOURCE_DIR}/cuda/*.cu")
    list(SORT DSI_STUDIO_CUDA)
endif()

add_executable(dsi_studio
    ${DSI_STUDIO_EXEC}
    ${DSI_STUDIO_SOURCES}
    ${DSI_STUDIO_CUDA}
    ${DSI_STUDIO_FORMS}
    ${DSI_STUDIO_HEADERS}
    ${DSI_STUDIO_RESOURCES}
)

set_target_properties(dsi_studio PROPERTIES
    CXX_STANDARD 17
    CXX_EXTENSIONS NONE
    LINKER_LANGUAGE CXX
)

target_compile_definitions(dsi_studio PUBLIC QT6_PATCH TIPL_USE_QT)
target_compile_definitions(dsi_studio PRIVATE
    DSI_STUDIO_LOGIN=""
    GOOGLE_CLIENT_ID=""
    GOOGLE_CLIENT_SECRET=""
    GOOGLE_DEVICE_CLIENT_ID=""
    GOOGLE_DEVICE_CLIENT_SECRET=""
)

if(ENABLE_CUDA)
    target_compile_definitions(dsi_studio PUBLIC TIPL_USE_CUDA)
    if(NOT PREBUILT_CUDA_LIB)
        set_property(TARGET dsi_studio PROPERTY CUDA_RUNTIME_LIBRARY Static)
        target_compile_options(dsi_studio PRIVATE
            $<$<COMPILE_LANGUAGE:CUDA>:--extended-lambda>
            $<$<COMPILE_LANGUAGE:CUDA>:-allow-unsupported-compiler>
            $<$<AND:$<COMPILE_LANGUAGE:CUDA>,$<CXX_COMPILER_ID:MSVC>>:-Xcompiler=/utf-8,/Zc:__cplusplus>
        )
    endif()
endif()

target_include_directories(dsi_studio PUBLIC
    ${CMAKE_SOURCE_DIR}/libs
    ${CMAKE_SOURCE_DIR}/libs/dsi
    ${CMAKE_SOURCE_DIR}/libs/tracking
    ${CMAKE_SOURCE_DIR}/libs/mapping
    ${CMAKE_SOURCE_DIR}/dicom
    ${CMAKE_SOURCE_DIR}
    ${CMAKE_BINARY_DIR}
    ${TIPL_DIR}
    ${MATIO_INCLUDE_DIR}
)

target_link_libraries(dsi_studio PRIVATE
    Qt6::Core
    Qt6::Gui
    Qt6::OpenGL
    Qt6::OpenGLWidgets
    Qt6::Charts
    Qt6::Network
    Qt6::Widgets
    Qt6::Svg
    OpenGL::GL
    OpenGL::GLU
    ${MATIO_LIBRARY}
    ${HDF5_LIBRARY}
    ${SZIP_LIBRARY}
    ZLIB::ZLIB
    Threads::Threads
    ${CMAKE_DL_LIBS}
)

if(ENABLE_CUDA)
    if(PREBUILT_CUDA_LIB)
        if(MSVC)
            target_link_options(dsi_studio PRIVATE "/WHOLEARCHIVE:${PREBUILT_CUDA_LIB}")
            target_link_libraries(dsi_studio PRIVATE "${PREBUILT_CUDA_LIB}" CUDA::cudart_static)
        elseif(UNIX AND NOT APPLE)
            target_link_libraries(dsi_studio PRIVATE -Wl,--whole-archive "${PREBUILT_CUDA_LIB}" -Wl,--no-whole-archive CUDA::cudart_static)
        else()
            target_link_libraries(dsi_studio PRIVATE "${PREBUILT_CUDA_LIB}" CUDA::cudart_static)
        endif()
    else()
        target_link_libraries(dsi_studio PRIVATE CUDA::cudart_static)
    endif()
endif()
