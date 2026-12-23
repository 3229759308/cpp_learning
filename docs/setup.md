# 现代 C++23 学习仓库环境搭建记录

本文记录本仓库（`cpp_learning`）在「阶段 0：工程化前置准备」中完成的所有环境与工具链配置，方便后续复盘，也方便新克隆本仓库的学习者理解每一份配置文件的作用并快速复现。

---

## 整体配置一览

| 文件 / 目录 | 作用 |
| :--- | :--- |
| [CMakeLists.txt](../CMakeLists.txt) | 根构建配置：C++23 标准、公共编译警告、Sanitizer、GoogleTest 与子目录管理 |
| [CMakePresets.json](../CMakePresets.json) | 标准化 `debug` / `release` 的配置、编译与测试预设 |
| [.clang-format](../.clang-format) | 自动代码排版规则（缩进、折行、指针位置等） |
| [.clang-tidy](../.clang-tidy) | 静态代码分析规则（内存/Bug/现代 C++/性能/可读性） |
| [.github/workflows/ci.yml](../.github/workflows/ci.yml) | GitHub Actions 云端持续集成流水线 |
| [.coderabbit.yaml](../.coderabbit.yaml) | PR 自动代码审查策略（聚焦内存安全与现代 C++ 写法） |
| [.gitignore](../.gitignore) | 忽略构建产物、clangd 缓存与本地编辑器配置 |
| [.script/](../.script/) | 本地命令行快捷脚本与按目录自动生效的 Shell 环境钩子 |

---

## 一、系统依赖与工具链安装

开发环境与云端 CI 统一基于 **Ubuntu 24.04**，核心依赖均通过系统包管理器安装：

```bash
sudo apt-get update
sudo apt-get install -y \
  cmake \
  build-essential \
  libgtest-dev \
  clang-format \
  clang-tidy
```

各组件职责：

- `build-essential`：提供 `g++`、`make` 等基础编译工具（Ubuntu 24.04 默认 GCC 13，完整支持 C++23 常用特性）。
- `cmake`：跨平台构建系统生成器（要求 >= 3.22，支持 `CMakePresets.json` v3）。
- `libgtest-dev`：GoogleTest 单元测试框架开发包。
- `clang-format` / `clang-tidy`：代码格式化与静态分析工具（`clang-tidy` 包同时提供 `run-clang-tidy` 并发执行脚本）。

---

## 二、构建系统：Modern CMake + CMakePresets

### 1. 根 `CMakeLists.txt` 设计要点

1. **统一语言标准与可移植性**：
   - 强制 `C++23`（`CMAKE_CXX_STANDARD 23` + `CMAKE_CXX_STANDARD_REQUIRED ON`），关闭编译器私有扩展（`CMAKE_CXX_EXTENSIONS OFF`）。
2. **导出编译数据库（`compile_commands.json`）**：
   - 开启 `CMAKE_EXPORT_COMPILE_COMMANDS ON`，并在根目录维护软链接 `compile_commands.json -> build/debug/compile_commands.json`，让编辑器插件 `clangd` 和静态分析工具 `clang-tidy` 能准确读取每个源文件的编译参数与头文件路径。
3. **用 `INTERFACE` 库集中管理编译选项**：
   - 定义虚拟目标 `project_options`，不污染全局作用域，子项目按需 `target_link_libraries(<target> PRIVATE project_options)` 即可继承：
     - 严格警告：`-Wall -Wextra -Wpedantic`
     - Debug 模式内存与未定义行为检测（由 `ENABLE_SANITIZERS` 控制）：`-fsanitize=address,undefined -fno-omit-frame-pointer`（同时加入链接选项），运行程序和测试时可第一时间捕获越界读写、释放后使用、内存泄漏、有符号整数溢出等 UB。
4. **集成单元测试**：
   - 顶层调用 `enable_testing()` 和 `find_package(GTest REQUIRED)`，各子项目只需链接 `GTest::gtest_main` 并通过 `gtest_discover_tests(...)` 注册用例即可接入 CTest。
5. **代码分层**：
   - `playground/`：轻量语法实验与验证代码（初始含 `hello_world.cpp`）。
   - `projects/`：按 [roadmap.md](roadmap.md) 推进的阶段性实战项目，每新建一个项目在根 `CMakeLists.txt` 中 `add_subdirectory(...)` 引入。

### 2. `CMakePresets.json` 双配置预设

为了避免每次手写冗长的 `cmake -B ... -DCMAKE_BUILD_TYPE=...`，配置了两套预设：

| 预设名 | 构建目录 | 构建类型 | Sanitizer | 典型用途 |
| :--- | :--- | :--- | :--- | :--- |
| `debug` | `build/debug` | `Debug` | **ON**（ASan + UBSan） | 日常开发、单步调试、单元测试 |
| `release` | `build/release` | `Release`（`-O3`） | **OFF** | 性能测试、压测、验证优化编译无报错 |

同时配置了 `testPresets`（`debug` 预设 + `outputOnFailure: true`），测试失败时自动展开详细断言输出。

---

## 三、代码规范与静态分析

### 1. `.clang-format`（自动排版）

基于 `LLVM` 风格微调，只处理纯排版、绝不改变代码语义：

- 4 空格缩进（`IndentWidth: 4`）、单行上限 100 字符（`ColumnLimit: 100`）
- 指针与引用符号靠左贴近类型（`PointerAlignment: Left`，例如 `int* p`、`const std::string& s`）
- 最多保留 1 个连续空行（`MaxEmptyLinesToKeep: 1`）
- 自动补全命名空间尾注（`FixNamespaceComments: true`）
- 适配最新 C++ 语法（`Standard: Latest`、支持 Concepts / `requires` 子句排版）

> 建议在编辑器中同时开启 **Format on Save**，保存时即自动按该配置排版。

### 2. `.clang-tidy`（静态分析）

采用**白名单策略**（先 `-*` 全部关闭，再按需启用），兼顾严谨度与学习体验：

- **核心检查分组**：
  - `clang-analyzer-*`：空指针解引用、资源泄漏、逻辑死分支等路径分析
  - `bugprone-*` / `cert-*`：悬空句柄、use-after-move、隐式截断、错误 `sizeof` 等高危坑
  - `cppcoreguidelines-*`：窄化转换、对象切片、不当强制转型等
  - `modernize-*`：引导使用 `nullptr`、`override`、`make_unique`/`make_shared`、范围 for、基于值传递等现代写法
  - `performance-*`：避免无意义拷贝、低效容器操作、缺失 `noexcept` 移动构造等
  - `readability-*`：提升可读性与 `const` 正确性
- **刻意排除的吵闹规则**：注释掉了 `modernize-use-auto`、`misc-no-recursion`、`modernize-use-nodiscard`、`cppcoreguidelines-pro-type-member-init` 等容易在学习代码里产生大量干扰警告的项。
- **降噪配置**：`HeaderFilterRegex: '.*(projects|playground)/.*'` 确保只报告本项目头文件中的问题，不把标准库或 GTest 头文件里的警告刷屏。

---

## 四、自动化 CI 与 PR 代码审查

### 1. GitHub Actions（`.github/workflows/ci.yml`）

每次向 `main` 分支 `push` 或提交 `Pull Request` 时，在 `ubuntu-24.04` 环境中自动串联 5 步检查：

1. `clang-format --dry-run --Werror`：校验 `playground/` 和 `projects/` 下所有 C/C++ 文件格式无差异。
2. `cmake --preset debug` + `cmake --build --preset debug`：验证 Debug + Sanitizer 编译通过。
3. `ctest --preset debug`：运行全部单元测试。
4. `run-clang-tidy -p build/debug -quiet '.*(playground|projects)/.*'`：执行全量静态分析。
5. `cmake --preset release` + `cmake --build --preset release`：验证 Release 优化编译通过。

### 2. CodeRabbit（`.coderabbit.yaml`）

配置中文自动 PR 审查，按目录区分策略：

- 忽略 `docs/**` 和 `**/*.md`。
- `projects/**`：重点审查内存安全、UB、生命周期与悬空引用、RAII、移动语义、异常安全与边界条件（跳过已由 CI 把关的纯排版问题）。
- `playground/**`：仅提示明显逻辑错误、UB 或语言特性误解。

### 3. `.gitignore`

忽略本地构建目录（`build/`）、`clangd` 索引缓存（`.cache/`）、本地软链（`compile_commands.json`）、手动编译临时文件（`*.o`、`*.out`）及个人编辑器配置（`.vscode/`）。

---

## 五、本地命令行快捷脚本（`.script/`）

### 1. 设计原则

参考工程仓库的 `.script/` 交互习惯，但为本学习仓库做了极简化裁剪：

- **零额外运行环境依赖**：全部采用纯 Bash 编写，无需配置 Python `venv`、Docker 或任务 runner。
- **统一 `cpp-` 命令前缀**：避免与 Linux / Shell 内置命令（如 `test`）发生命名冲突。
- **相对路径定位根目录**：脚本自动解析自身位置向上找到仓库根目录（同时支持 `CPP_LEARNING_PATH` 环境变量覆盖），在任意子目录都能直接执行。

### 2. 脚本清单

| 脚本 | 核心能力 |
| :--- | :--- |
| [cpp-build](../.script/cpp-build) | 自动检测是否需要首次 `cmake --preset`、维护 `compile_commands.json` 软链、支持指定 `debug`/`release` 与单个 target 并行编译（`-r` 强制重新 configure） |
| [cpp-run](../.script/cpp-run) | 自动调用 `cpp-build` 编译指定 target，查找构建产物并在**调用者当前目录** `exec` 执行，支持透传命令行参数 |
| [cpp-test](../.script/cpp-test) | 编译 `debug` 并执行 `ctest --preset debug`，支持按正则过滤用例（如 `cpp-test JsonParser`）或透传 `-V`、`--rerun-failed` 等参数 |
| [cpp-format](../.script/cpp-format) | 一键调用 `clang-format -i` 格式化源码；传 `--check` 时执行与 CI 一致的只读校验 |
| [cpp-check](../.script/cpp-check) | 本地 1:1 复现 `.github/workflows/ci.yml` 全部 5 步检查（`--fast` 可跳过 Release 编译），用于 push 前提前把关 |
| [cpp-clean](../.script/cpp-clean) | 安全清理 `build/` 或指定的 `build/debug`、`build/release` 目录 |

### 3. 项目级目录隔离（`env_setup.sh`）

为了不让本项目的脚本常驻全局 `PATH`、污染其他项目的终端环境，[env_setup.sh](../.script/env_setup.sh) 采用了**目录切换钩子（`chpwd`）**：

- 在 `zsh` 中通过 `add-zsh-hook chpwd _cpp_learning_sync_env` 监听每次 `cd`（在 `bash` 中通过 `PROMPT_COMMAND` 兼容）：
  - **进入本仓库或任意子目录**：将 `.script/` 加入 `PATH`、导出 `CPP_LEARNING_PATH`，并为 `zsh` 动态注册 `cpp-build` / `cpp-run` / `cpp-clean` 的 Tab 补全（自动扫描 `CMakeLists.txt` 中的 `add_executable` 目标名）。
  - **离开本仓库目录**：立即从 `PATH` 中移除 `.script/`、`unset CPP_LEARNING_PATH`、卸载补全并通过 `hash -r` 清除命令缓存。
- 路径匹配使用 `"${PWD}/"` 对照 `"${_CPP_LEARNING_ROOT}/"*`，避免误匹配同前缀目录。

---

## 六、新环境快速复现清单

如果你刚克隆本仓库到一台新的 Ubuntu 机器，按以下 5 步即可完全复现当前开发环境：

```bash
# 1. 安装基础工具链
sudo apt-get update && sudo apt-get install -y \
  cmake build-essential libgtest-dev clang-format clang-tidy

# 2. 进入仓库根目录，并将按目录生效的环境脚本接入 Shell（bash 用户改为 ~/.bashrc）
cd /path/to/cpp_learning
echo '[ -f "'"$(pwd)"'/.script/env_setup.sh" ] && source "'"$(pwd)"'/.script/env_setup.sh"' >> ~/.zshrc
source ~/.zshrc

# 3. 验证环境：编译并运行 playground 示例
cpp-run hello_world

# 4. 运行与云端 CI 对齐的完整本地检查
cpp-check

# 5. 验证目录隔离：离开仓库后命令自动卸载
cd /tmp && command -v cpp-build || echo "OK: 已自动卸载"
```

全部通过后，即可直接按照 [docs/roadmap.md](roadmap.md) 开始阶段 1 的项目开发。
