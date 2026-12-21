# C++ 开源项目复刻学习进度表

> **核心原则**：先看原项目接口与测试 → 自己动手硬写第一版 → 对比原作者源码重构 → 跑通单元测试与 Sanitizer 检查。

---

## 阶段 0：工程化前置准备（磨刀不误砍柴工）

在开始写第一个项目前，先把现代 C++ 的基础工具链搭好：

- [ ] **构建工具**：掌握基础 `CMakeLists.txt` 编写（设置 C++17/20 标准、添加可执行文件与库）
- [ ] **严格编译警告**：配置 `-Wall -Wextra -Wpedantic`（MSVC 下为 `/W4`）
- [ ] **内存与未定义行为检测**：在 Debug 模式下开启 `-fsanitize=address,undefined` (ASan + UBSan)
- [ ] **单元测试框架**：在项目中接入 `GoogleTest` 或 `Catch2`（推荐通过 CMake `FetchContent` 引入）
- [ ] **代码格式化与静态分析**：配置 `.clang-format` 与 `clang-tidy`

---

## 阶段 1：Modern C++ JSON 解析器（语法与值语义入门）

* **参考项目**：`nlohmann/json`（接口设计）、`leptjson`（解析逻辑）
* **目标代码量**：500 – 1,000 行
* **核心 C++ 特性**：`std::variant`、`std::string_view`、移动语义、运算符重载、异常处理

### 任务拆解
- [ ] **1.1 数据结构设计**
  - [ ] 定义 `JsonValue` 类，使用 `std::variant` 存储 `null`、`bool`、`double`、`std::string`、`Array`、`Object`
  - [ ] 使用 `std::visit` 实现类型分发与类型安全获取（如 `is_object()`、`as_string()`）
- [ ] **1.2 词法与语法解析（Parser）**
  - [ ] 使用 `std::string_view` 作为输入流，实现零拷贝扫描与空白符跳过
  - [ ] 实现基础类型解析：`null`、`true`/`false`、数字（含科学计数法）
  - [ ] 实现字符串解析（重点：处理 `\n`、`\t`、`\"` 及 Unicode `\uXXXX` 转义）
  - [ ] 递归实现数组 `[...]` 与对象 `{...}` 解析
- [ ] **1.3 错误处理与健壮性**
  - [ ] 设计自定义异常类或使用 `std::optional` / C++23 `std::expected` 返回精确的报错行号与列号
  - [ ] 编写边界测试用例（非法语法、深层嵌套、空字符串、非法数字）
- [ ] **1.4 序列化与易用接口**
  - [ ] 实现 `dump()` 方法，支持紧凑输出与带缩进的美化输出
  - [ ] 重载 `operator[]`（区分 `const` 与非 `const` 版本），支持 `json["a"][0] = 42` 链式读写
  - [ ] 实现移动构造与移动赋值，确保返回大对象时无多余拷贝

---

## 阶段 2：光线追踪渲染器（OOP 与多线程正反馈）

* **参考项目**：*Ray Tracing in One Weekend*
* **目标代码量**：800 – 1,500 行
* **核心 C++ 特性**：继承与多态、虚析构函数、智能指针、运算符重载、多线程并行

### 任务拆解
- [ ] **2.1 数学基础库**
  - [ ] 实现 `Vec3` 类，重载 `+`、`-`、`*`、`/`、`+=` 等运算符，合理使用 `constexpr` 和 `inline`
  - [ ] 实现 `Ray`（光线）类与 PPM 格式图片输出，成功渲染出一张渐变背景图
- [ ] **2.2 面向对象与场景管理**
  - [ ] 定义抽象基类 `Hittable`（含纯虚函数 `hit()` 与**虚析构函数**）
  - [ ] 实现 `Sphere`（球体）子类，使用 `override` 和 `final` 关键字
  - [ ] 实现 `HittableList`，使用 `std::vector<std::shared_ptr<Hittable>>` 管理场景物体
- [ ] **2.3 材质系统与光线反弹**
  - [ ] 定义抽象基类 `Material`（漫反射 `Lambertian`、金属 `Metal`、玻璃折射 `Dielectric`）
  - [ ] 实现抗锯齿（多重采样）与相机景深（Defocus Blur）
- [ ] **2.4 并发加速（进阶）**
  - [ ] 使用 `std::thread` 或 `std::async` 按图像行/块切分任务进行多线程渲染
  - [ ] 对比单线程与多线程的渲染耗时，确保无数据竞争（可用 ThreadSanitizer 验证）

---

## 阶段 3：迷你版 STL（模板泛型与底层内存管理）

* **参考项目**：`MyTinySTL`
* **目标代码量**：1,500 – 3,000 行
* **核心 C++ 特性**：模板编程、完美转发、右值引用、`placement new`、RAII、C++20 Concepts

### 任务拆解
- [ ] **3.1 智能指针 (`unique_ptr` & `shared_ptr`)**
  - [ ] 实现 `unique_ptr`：禁用拷贝（`= delete`）、支持移动语义、支持自定义删除器
  - [ ] 实现 `shared_ptr`：手写控制块、使用 `std::atomic<size_t>` 实现线程安全引用计数
  - [ ] 实现 `weak_ptr`：解决循环引用问题，实现 `lock()` 方法
- [ ] **3.2 字符串 (`string`)**
  - [ ] 严格遵守 **Rule of Five**（析构、拷贝构造、拷贝赋值、移动构造、移动赋值）
  - [ ] 使用 Copy-and-Swap 惯用法实现强异常安全的赋值运算符
  - [ ] （进阶）实现短字符串优化（SSO, Small String Optimization）
- [ ] **3.3 动态数组 (`vector`)**
  - [ ] 分离内存分配与对象构造：使用 `operator new` / `std::allocator` 分配原始内存，用 `placement new` 构造对象
  - [ ] 实现扩容机制，使用 `std::move_if_noexcept` 保证强异常安全
  - [ ] 使用**变参模板 + 完美转发 (`std::forward`)** 实现 `emplace_back`
- [ ] **3.4 迭代器与泛型约束**
  - [ ] 为自定义容器实现符合 STL 规范的迭代器与 `iterator_traits`
  - [ ] 尝试使用 C++20 `Concepts` 约束模板参数，替代传统的 SFINAE (`std::enable_if`)

---

## 阶段 4：工程实战（二选一或全刷）

### 方向 A：异步日志库（参考 `spdlog`）
- [ ] 实现日志级别过滤与前端接口，使用**变参模板**结合 `std::format`（或 `fmt` 库）格式化日志
- [ ] 使用 `std::mutex` + `std::condition_variable` 实现线程安全的双缓冲队列（生产者-消费者模型）
- [ ] 实现后台落盘线程，支持程序退出时优雅刷盘（Graceful Shutdown）
- [ ] 使用 `thread_local` 缓存线程 ID 或局部缓冲区以优化高并发性能

### 方向 B：迷你网络库（参考 `muduo`）
- [ ] 用 RAII 封装 Linux Socket、Epoll 文件描述符，确保异常退出时不泄漏 FD
- [ ] 实现核心 Reactor 事件循环（`EventLoop` + `Channel` + `Poller`）
- [ ] 使用 `std::function` + Lambda 表达式封装连接建立、消息到达、连接关闭回调
- [ ] 使用 `std::enable_shared_from_this` 管理 `TcpConnection` 生命周期，防止异步回调中的悬空指针
- [ ] 集成固定大小的线程池，实现 One Loop Per Thread 并发模型

---

## 现代 C++ 核心特性通关自查表

每当你在上述项目中**真正动手用过并理解原理**后，在下面打勾：

| 特性分类 | 核心知识点 | 掌握状态 |
| :--- | :--- | :---: |
| **资源与生命周期** | RAII 惯用法、`unique_ptr` / `shared_ptr` / `weak_ptr` | [ ] |
| **值语义与移动** | 左值/右值引用、`std::move`、Rule of Five、返回值优化 (RVO) | [ ] |
| **类型安全工具** | `std::variant`、`std::optional`、`std::string_view`、`std::any` | [ ] |
| **面向对象** | 虚析构函数、`override` / `final`、纯虚函数与接口隔离 | [ ] |
| **模板与泛型** | 变参模板、完美转发 (`std::forward`)、类型萃取、C++20 `Concepts` | [ ] |
| **函数式与编译期** | Lambda 表达式（捕获列表）、`std::function`、`constexpr` | [ ] |
| **并发编程** | `std::thread`、`std::mutex`、`std::condition_variable`、`std::atomic` | [ ] |
| **工程与调试** | CMake 构建、单元测试、ASan/UBSan 内存排错 | [ ] |