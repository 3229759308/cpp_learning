# cpp_learning

现代 C++23 开源项目复刻与工程化学习仓库。

本仓库目的是为了给学习c++的新人指出一条快速的学习路径

核心学习路线与进度见 [docs/roadmap.md](docs/roadmap.md)：**先看原项目接口与测试 → 自己动手实现第一版 → 对照源码重构 → 跑通单元测试与 Sanitizer 检查**。

---

## 技术栈与工程配置

- **语言标准**：C++23（`CMAKE_CXX_STANDARD 23`，关闭 GNU 扩展）
- **构建系统**：CMake >= 3.22 + `CMakePresets.json`（`debug` / `release` 双配置）
- **编译检查**：`-Wall -Wextra -Wpedantic`，Debug 模式默认开启 **ASan + UBSan**
- **单元测试**：GoogleTest + CTest
- **代码质量**：`.clang-format`、`.clang-tidy`、GitHub Actions CI（[ci.yml](.github/workflows/ci.yml)）

---

## 目录结构

```text
cpp_learning/
├── CMakeLists.txt           # 根构建配置与全局 project_options
├── CMakePresets.json        # debug / release 构建与测试预设
├── .clang-format            # 代码排版规范
├── .clang-tidy              # 静态分析规则
├── .github/workflows/ci.yml # 云端 CI（格式检查 / 编译 / 单测 / clang-tidy）
├── .script/                 # 本地命令行快捷脚本（按目录自动生效）
├── docs/
│   ├── roadmap.md           # 学习路线与任务清单
│   └── setup.md             # 环境搭建与工具链配置记录
├── playground/              # C++ 语法与特性实验代码
└── projects/                # 阶段性复刻项目
```

---

## 环境准备

Ubuntu / Debian 下安装所需工具链：

```bash
sudo apt-get update
sudo apt-get install -y \
  cmake \
  build-essential \
  libgtest-dev \
  clang-format \
  clang-tidy
```

---

## 快速开始

### 1. 启用快捷命令（推荐）

在仓库根目录下将 `.script/env_setup.sh` 加入 `~/.zshrc`（或 `~/.bashrc`）：

```bash
echo "source \"$(pwd)/.script/env_setup.sh\"" >> ~/.zshrc
source ~/.zshrc
```

> 该脚本通过目录切换钩子实现**项目级隔离**：仅当终端位于本仓库（或其子目录）时才把 `cpp-*` 命令加入 `PATH` 并开启 `zsh` Tab 补全；离开仓库目录后自动卸载，不污染其他项目环境。

### 2. 常用命令

| 命令 | 示例 | 说明 |
| :--- | :--- | :--- |
| `cpp-build` | `cpp-build` / `cpp-build release` / `cpp-build hello_world` | 自动配置并并行编译（默认 `debug`，加 `-r` 强制重新配置） |
| `cpp-run` | `cpp-run hello_world` / `cpp-run release hello_world -- arg1` | 编译并在当前目录直接运行目标可执行文件 |
| `cpp-test` | `cpp-test` / `cpp-test JsonParser` / `cpp-test -V` | 编译 `debug` 并运行 CTest 单元测试 |
| `cpp-format` | `cpp-format` / `cpp-format --check` | 按 `.clang-format` 格式化代码（`--check` 仅检查不修改） |
| `cpp-check` | `cpp-check` / `cpp-check --fast` | 本地一键运行与云端 CI 完全一致的 5 步检查（`--fast` 跳过 release） |
| `cpp-clean` | `cpp-clean` / `cpp-clean debug` / `cpp-clean release` | 清理 `build/` 构建产物 |

### 3. 原生 CMake 命令（不依赖脚本）

```bash
# Debug 配置、编译与测试（含 ASan/UBSan）
cmake --preset debug
cmake --build --preset debug -j$(nproc)
ctest --preset debug

# Release 配置与编译（-O3）
cmake --preset release
cmake --build --preset release -j$(nproc)
```

---

## 日常开发工作流

```bash
# 1. 开发与调试单个目标
cpp-run hello_world

# 2. 跑单元测试（支持正则过滤）
cpp-test

# 3. 提交前一键格式化并跑完整本地 CI 检查
cpp-format
cpp-check
```

---

## 添加新项目指南

以新增 `projects/01_json_parser` 为例：

1. 在根目录 `CMakeLists.txt` 中引入子目录：

   ```cmake
   add_subdirectory(projects/01_json_parser)
   ```

2. 在 `projects/01_json_parser/CMakeLists.txt` 中定义目标并链接 `project_options`（如需单元测试，链接 `GTest::gtest_main`）：

   ```cmake
   add_executable(json_demo main.cpp)
   target_link_libraries(json_demo PRIVATE project_options)

   add_executable(json_test test_json.cpp)
   target_link_libraries(json_test PRIVATE project_options GTest::gtest_main)
   include(GoogleTest)
   gtest_discover_tests(json_test)
   ```

3. 运行 `cpp-build -r` 重新配置并编译，之后即可通过 `cpp-run json_demo` 和 `cpp-test` 调试与验收。

---

## 规划项目一览

| 阶段 | 项目 | 核心 C++ 特性 |
| :--- | :--- | :--- |
| 阶段 0 | 工程化前置准备 | CMake Presets、ASan/UBSan、GTest、`clang-format`、`clang-tidy`、CI |
| 阶段 1 | Modern C++ JSON 解析器 | `std::variant`、`std::string_view`、移动语义、运算符重载、异常处理 |
| 阶段 2 | 光线追踪渲染器 | 继承多态、智能指针、`constexpr`、多线程并行 |
| 阶段 3 | 迷你版 STL | 模板与完美转发、`placement new`、RAII、Rule of Five、C++20 Concepts |
| 阶段 4 | 异步日志库 / 迷你网络库 | 并发队列、`std::format`、Linux Epoll、Reactor、线程池 |

详细任务拆解与进度追踪请查看 [docs/roadmap.md](docs/roadmap.md)。
