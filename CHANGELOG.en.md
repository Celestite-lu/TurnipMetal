<!-- SPDX-License-Identifier: BSD-2-Clause-Patent -->
# Changelog

[中文](CHANGELOG.md)

## 1.0.0

2026-12-28

The first version: a complete driver that runs Apple's Metal natively on Qualcomm Adreno GPUs, with the user-space driver, the shader compiler and the scheduling core for the kernel.

- **Metal 3 and Metal 4**: hardware ray tracing, mesh shaders, tile shaders, sparse resources, function pointers and the machine learning encoder; 99.87% of the shaders that come with the system compile.
- **Performance**: about 4,500 in MotionMark 1.3.1; 32 microseconds to submit a job and wait for it to finish.
- **Graphics and compute**: OpenGL, OpenCL, WebGPU, PyTorch, MLX and llama.cpp all work.
- **Porting**: every Snapdragon 8 Elite device uses the same driver bundle, and a new one only needs its firmware and glue code; see the [porting guide](docs/PORTING.en.md).
