<!-- SPDX-License-Identifier: BSD-2-Clause-Patent -->
<div align="center">

# TurnipMetal

**让 Apple 的 Metal 原生运行在高通 Adreno GPU 上**

面向 Adreno 的完整 Metal 驱动：用户态驱动、着色器编译器和内核调度核心。<br>
系统把它当作一块普通的 GPU 加载，桌面、应用和机器学习框架无需改动。

[English](README.md) · [架构](docs/ARCHITECTURE.zh-CN.md) · [移植](docs/PORTING.zh-CN.md) · [构建](docs/BUILDING.zh-CN.md) · [测试](docs/TESTING.zh-CN.md)

</div>

> **预览版**：驱动仍在快速开发。它需要一个实现 [`gpu_abi.h`](gpu_abi.h) 的 XNU 内核，不能安装到普通的 Mac 上。

## 特点

- **Metal 3 与 Metal 4**：两套接口共用一个录制层；资源、屏障和同步规则只实现一次。
- **直接编译到机器码**：着色器从 Metal 的中间码（AIR）编译为 Adreno 机器码，不经过 SPIR-V 或 Vulkan 转译。编译在系统的编译服务中进行，结果进入系统的着色器缓存。
- **以 Mesa 为基础**：分块渲染、帧缓冲压缩和硬件勘误来自 Mesa 的 Turnip 与 ir3，由上游持续维护。
- **包含内核核心**：内存归还、跨进程时间线、多队列抢占和按用时公平调度，与芯片无关；硬件驱动只需实现一个头文件。
- **图形与计算**：支持 OpenGL、WebGPU，以及 PyTorch、MLX 和 llama.cpp。
- **行为可预期**：不支持的功能明确报错，不静默降级；用户态没有运行时开关。

## 支持状态

### GPU 与系统

| GPU | 芯片 | 系统 | 状态 |
| --- | --- | --- | --- |
| Adreno 830 | 骁龙 8 至尊版（SM8750） | macOS 27 | ✅ 一加平板 2 Pro 日常使用 |
| Adreno 830 | 骁龙 8 至尊版（SM8750） | macOS 27 | 🟡 一加 13：可以构建，移植进行中 |

骁龙 8 至尊版各机型的 GPU 相同，可以共用同一份驱动包。Adreno 830 的硬件驱动位于 [onepluspad-2pro-macos](https://github.com/yzddmr6/onepluspad-2pro-macos)，设备只需提供固件和接线代码，见[移植](docs/PORTING.zh-CN.md)。

### 功能

| 功能 | 状态 | 说明 |
| --- | :---: | --- |
| 渲染、计算、拷贝 | ✅ | 间接命令缓冲可由 GPU 写入绘制命令 |
| Metal 4 | 🟡 | 队列、参数表、编译器、屏障、计时；暂无张量与纹理视图池 |
| 曲面细分、多重采样、可编程混合 | ✅ | |
| SIMD 组矩阵、重心坐标 | ✅ | |
| OpenGL | ✅ | 经系统自带的渲染器 |
| 光线追踪、网格着色器 | ❌ | 计划中 |
| 稀疏资源、函数指针、动态库 | ❌ | 计划中 |
| tile 着色器 | ❌ | |

GPU 家族报告为 Apple 1–3、Mac 1–2、Common 1–3 和 Metal 4。

## 性能

一加平板 2 Pro，默认设置，同一版本的系统和驱动：

| 项目 | 结果 |
| --- | ---: |
| 网页滚动 | 115 帧/秒（屏幕 120 Hz） |
| MotionMark 1.3.1（Safari） | 3,471 |
| 提交一个任务并等它完成 | 24 µs |
| 应用首次打开 GPU | 20 ms |
| MLX，Qwen3 0.6B（4 位量化） | 75 词/秒 |
| MLX 单精度矩阵乘法，2048 × 2048 | 286 GFLOPS |

测试方法见[测试](docs/TESTING.zh-CN.md)。

## 架构

```mermaid
flowchart TB
    subgraph app["应用进程"]
        framework["Metal.framework（系统）"] --> driver["driver<br/>Metal 的规则"]
        driver --> backend["backend<br/>Adreno 的规则，内含 Mesa Turnip"]
    end
    subgraph service["系统的 Metal 编译服务"]
        compiler["compiler<br/>AIR → NIR → 机器码"]
    end
    subgraph kernel["XNU 内核"]
        core["kernel<br/>内存、时间线、调度"]
        chip["硬件驱动（由系统项目提供）<br/>供电、命令环、恢复"]
        core -- "GpuHardware.h" --> chip
    end
    framework -- "缓存中没有的着色器" --> compiler
    compiler -- "shader_abi.h" --> driver
    backend -- "gpu_abi.h" --> core
    chip --> hw["Adreno"]
```

三条设计原则：

1. **每个事实只由一处掌管。** 内存能否收回只由内核判断，影响机器码的状态只由一个头文件定义。
2. **系统和上游已有的不重写。** 命令缓冲的状态、反射和缓存归 Metal.framework，硬件细节归 Mesa。
3. **差别只落在一处。** 换芯片、换系统、换设备各有固定的位置，其他代码不需要知道。

| 目录 | 职责 |
| --- | --- |
| `gpu_abi.h`、`shader_abi.h` | 两份接口：用户态与内核、编译器与驱动 |
| `driver/` | Metal 对象：资源、编码器、管线、屏障 |
| `backend/` | 把要画的内容变成 Adreno 命令 |
| `compiler/` | 着色器编译 |
| `mesa/` | 对 Mesa 的补丁 |
| `kernel/` | 内存、时间线、调度；对硬件的要求写在 `GpuHardware.h` |

## 与其他路线的比较

| | 转译到 Vulkan | 自写命令流 | TurnipMetal |
| --- | --- | --- | --- |
| 代表 | [AdrenoMetal](https://github.com/UniXNU/AdrenoMetal) | [NativeMetal](https://github.com/UniXNU/NativeMetal) | |
| 着色器 | AIR → SPIR-V → NIR | AIR → NIR，自写解析和优化 | AIR → NIR，解析用上游 LLVM |
| 编译位置 | 应用进程 | 应用进程 | 系统的编译服务 |
| 硬件细节 | Turnip，中间隔着转译层 | 自行实现 | Turnip，直接调用 |
| 命令缓冲、反射、缓存 | 自写 | 自写 | 系统提供 |
| 用户态代码 | 约 5.4 万行 | 约 17.9 万行 | 约 1.6 万行 |
| 提交一个任务并等它完成 | 204 µs | 67 µs | 24 µs |
| 适合 | 快速支持一款新 GPU | 每帧绘制数以千计的游戏 | 完整的桌面系统，长期维护 |

数据取自同一台平板，各路线的提交和测试条件见[架构](docs/ARCHITECTURE.zh-CN.md)。

## 使用

- **一加平板 2 Pro**：安装 [onepluspad-2pro-macos](https://github.com/yzddmr6/onepluspad-2pro-macos)，驱动已包含在内。
- **其他设备或系统**：从[移植指南](docs/PORTING.zh-CN.md)开始。

| 要移植到 | 需要做的 |
| --- | --- |
| 另一台骁龙 8 至尊版设备 | 使用现成的硬件驱动，提供 GPU 固件和接线代码；TurnipMetal 无需改动 |
| 另一颗 Adreno | 编写硬件驱动，实现 `kernel/GpuHardware.h`；着色器和命令流的差别由 Mesa 处理 |
| 另一个 Apple 系统 | 提供实现 `gpu_abi.h` 的内核，可直接使用 `kernel/` |

## 构建

```bash
tools/build            # 得到 build/TurnipMetal.bundle
tools/test             # 不需要设备的全部测试
```

在 Linux 上构建，工具链位于容器中，macOS SDK 需自行从 Xcode 提取。每个 [Release](../../releases) 附有在真机上通过全量测试的驱动包。

## 参与

欢迎提交新设备、新芯片和新系统的移植。开始前请阅读[参与贡献](CONTRIBUTING.zh-CN.md)：核心代码不认识具体设备，声称支持的功能需要附上真机测试结果。

## 致谢

TurnipMetal 建立在以下工作之上：

- [Mesa](https://mesa3d.org/) 与 freedreno：Turnip 和 ir3 完成了最困难的部分；
- [LLVM](https://llvm.org/)：读取 Metal 的中间码；
- UniXNU 的 [ArmSmmu4K](https://github.com/UniXNU/ArmSmmu4K)：页表；
- Shad0w23333 的 [Adreno830](https://github.com/Shad0w23333/Adreno830)：内核核心在它的硬件驱动上长成；
- Leo Zhang、HuJK、Thxsry、Snapintosh 和各位贡献者。

相关项目：[AetherMetal](https://github.com/AristraHane/AetherMetal) 将 TurnipMetal 移植到 iOS 27 和 Adreno 840。

完整清单见 [NOTICE](NOTICE)。

## 许可

[BSD-2-Clause-Patent](LICENSE)；`kernel/` 与 Mesa 补丁为 MIT，以各文件的 SPDX 标识为准。

本项目与 Apple、高通和 Mesa 项目无隶属关系。Metal、macOS 和 iOS 是 Apple Inc. 的商标，Adreno 和 Snapdragon 是 Qualcomm 的商标。
