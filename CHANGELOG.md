<!-- SPDX-License-Identifier: BSD-2-Clause-Patent -->
# 更新记录

[English](CHANGELOG.en.md)

## 1.0.0

2026-12-28

第一个版本：让 Apple 的 Metal 原生运行在高通 Adreno GPU 上的完整驱动，包括用户态驱动、着色器编译器与内核调度核心。

- **Metal 3 与 Metal 4**：支持硬件光线追踪、网格着色器、瓦片着色器、稀疏资源、函数指针与机器学习编码器，系统自带的着色器 99.87% 可以编译。
- **性能**：MotionMark 1.3.1 约 4,500；提交一个任务并等它完成 32 微秒。
- **图形与计算**：OpenGL、OpenCL、WebGPU，以及 PyTorch、MLX 与 llama.cpp 都可以使用。
- **移植**：骁龙 8 至尊版各机型共用同一份驱动包，新设备只需提供固件与接线代码，见[移植指南](docs/PORTING.md)。
