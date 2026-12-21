cmake_minimum_required(VERSION 3.22)
project(cpp_learning LANGUAGES CXX)

# 1. 统一 C++ 语言标准
set(CMAKE_CXX_STANDARD 23)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

# 2. 导出编译数据库，供 clangd 和 clang-tidy 读取
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)

# 3. 定义全局公共编译选项（Modern CMake 的核心写法）
option(ENABLE_SANITIZERS "Enable AddressSanitizer and UndefinedBehaviorSanitizer" ON)

add_library(project_options INTERFACE)
target_compile_options(project_options INTERFACE
    -Wall
    -Wextra
    -Wpedantic
)

if(ENABLE_SANITIZERS AND CMAKE_BUILD_TYPE STREQUAL "Debug")
    target_compile_options(project_options INTERFACE
        -fsanitize=address,undefined
        -fno-omit-frame-pointer
    )
    target_link_options(project_options INTERFACE
        -fsanitize=address,undefined
    )
endif()

# 4. 启用单元测试框架
enable_testing()
find_package(GTest REQUIRED)

# 5. 引入子目录
add_subdirectory(playground)
# add_subdirectory(projects/01_json_parser)