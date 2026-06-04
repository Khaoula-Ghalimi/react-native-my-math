project(MyMath)
cmake_minimum_required(VERSION 3.9.0)

set (PACKAGE_NAME MyMath)
set (CMAKE_VERBOSE_MAKEFILE ON)
set (CMAKE_CXX_STANDARD 20)
message(STATUS "CMAKE_SOURCE_DIR = ${CMAKE_SOURCE_DIR}")
message(STATUS "CMAKE_CURRENT_SOURCE_DIR = ${CMAKE_CURRENT_SOURCE_DIR}")
# 🔥 1. Définir le chemin absolu vers votre dossier node_modules
set(NODE_MODULES_DIR "${CMAKE_SOURCE_DIR}/../../node_modules")

# Enable Raw Props parsing in react-native (for Nitro Views)
add_compile_options(-DRN_SERIALIZABLE_STATE=1)

# Define C++ library and add all sources
add_library(${PACKAGE_NAME} SHARED
        src/main/cpp/cpp-adapter.cpp
)

# Add Nitrogen specs :)
include(${CMAKE_SOURCE_DIR}/../nitrogen/generated/android/MyMath+autolinking.cmake)

# 🔥 2. Remplacement de include_directories par target_include_directories (recommandé par CMake)
# C'est ici que l'on indique au compilateur où trouver "VisionCamera/HybridFrameSpec.hpp"
target_include_directories(
        ${PACKAGE_NAME}
        PRIVATE
        "src/main/cpp"
        "../cpp"
        "${CMAKE_SOURCE_DIR}/../nitrogen/generated/shared/c++"
        "${CMAKE_SOURCE_DIR}/../nitrogen/generated/android/c++"
        "${CMAKE_SOURCE_DIR}/../nitrogen/generated/android"

        "${NODE_MODULES_DIR}/react-native-vision-camera/android/build/headers/visioncamera"
)

find_library(LOG_LIB log)

# Link all libraries together
file(GLOB VISION_CAMERA_LIB
  "${NODE_MODULES_DIR}/react-native-vision-camera/android/build/intermediates/cxx/${CMAKE_BUILD_TYPE}/*/obj/${ANDROID_ABI}/libVisionCamera.so"
)

target_link_libraries(
  ${PACKAGE_NAME}
  ${LOG_LIB}
  android
  ${VISION_CAMERA_LIB}
)