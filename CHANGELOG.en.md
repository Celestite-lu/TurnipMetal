<!-- SPDX-License-Identifier: BSD-2-Clause-Patent -->
# Changelog

[中文](CHANGELOG.md)

## 1.3.0

2027-01-02

Supports the Apple 4 to Apple 7, Metal 3 and Mac Catalyst feature sets, adds temporal upscaling to MetalFX, and fixes problems in the compiler, textures and command queues. Large shaders compile in about 70% less time, and Flutter applications take 45% less GPU time per frame. On the Adreno 830, 407 of 408 conformance tests pass; the other occasionally misses a presentation handler added after the commit, as in 1.2.0.

### Features

- **Metal feature sets**: supports Apple 4 to Apple 7, Metal 3 and Mac Catalyst 1 and 2, of which Apple 7, Metal 3 and Mac Catalyst are by @wuyi-levard (#54, #55, #91). Metal Performance Shaders and Core Image can use their shaders for Apple GPUs, llama.cpp multiplies matrices on the GPU, Metal 4 programs get a residency set from their layer, and MoltenVK in Mac Catalyst applications creates its pipelines. Features that are not supported yet return an error with the reason; see the [table of Metal features](docs/COVERAGE.en.md).
- **MetalFX**: supports temporal upscaling, in part by @wuyi-levard. Its neural network runs on the GPU and takes about 16 ms a frame for an output of 1696x1200. Frame interpolation is not available yet; please leave it off in games.
- **Tile shading**: supports fragment functions as tile functions, and imageblocks that share memory with the color attachments, by @wuyi-levard (#69, #72); fixes draws after a tile function that followed the attachment map, by @wuyi-levard (#90); fixes tile memory that did not recover from a failed allocation, in part by @stmtc233 (#85, #87).
- **Shared events**: uses the system's shared events, which IOSurface can wait for, and removes an error that Metal 4 programs wrote to the system log with every frame, by @wuyi-levard (#65).
- **Shading language**: supports `madsat` for 64-bit integers, internal functions of the same name in a dynamic library and a program, resource pointers that meet after a branch, and copies of resource arrays, by @cyq1017 (#75, #76, #77, #95); atomic operations keep the memory order that a shader asks for.

### Performance

- **Wide-color pictures**: skips a format conversion that is not needed when a whole surface is redrawn. Flutter applications take 2.9 ms of GPU time per frame instead of 5.3 ms.
- **Shader compilation**: improves shaders with a large `switch`. One with 800 branches, tested on a computer, compiles in 3.4 seconds instead of 11.3 and uses 210 MB of memory instead of 2.1 GB.
- **SIMD shuffle**: `simd_shuffle` from a constant lane is one instruction instead of a loop, by @chentairan (#83).
- **Indirect command buffers**: no longer read back the pipeline state of every command when executed, in part by @scmmm (#84).

### Fixes

- **Texture writes**: fixes levels of the system's variable blur that were not written, and writes to textures that are only read; fixes GPU page faults caused by blur effects (#89).
- **Texture copies**: fixes how levels are matched and reads and writes with any row stride, by @cyq1017 (#78, #79); fixes mapping updates of the small levels of sparse textures, in part by @ydog0654 (#92).
- **Out of bounds and misses**: reads past the end of a cube texture return zero, and a ray query that missed no longer reads an instance, by @cyq1017 (#73, #74).
- **Queues and samplers**: a closed command queue is released in time, object and mesh functions use linked functions of their own, and samplers are no longer created twice, by @cyq1017 (#80, #81, #82).
- **Conformance tests**: adds cases for samplers, multisampling, quad groups, bfloat and texture atomics, in part by @cyq1017 (#96, #97).

## 1.2.0

2026-12-31

Matrix products are faster, a picture no longer stalls after a pause, and more mathematical functions follow the standard.

- **Matrix products**: threads exchange about half as much data, and matrices of 16 bits are no longer widened first. Small loops that index temporary arrays are unrolled, so matrix-vector products stay out of slow private memory, by @wuyi-levard.
- **Pictures**: scrolling after a pause of some seconds no longer maps the memory again: clearing a surface of 204 MiB after 3.2 idle seconds went from 20.2 to 6.8 ms. The memory of temporary textures is used again, and making one of 2048x2048 went from 2.55 to 0.31 ms. Textures that can be viewed in other formats are compressed too, by @Kkverse404; shaders like those of window shadows batch their texture reads, by @stmtc233; passes of a clear and one draw render in the faster way, by @wuyi-levard.
- **Residency sets**: a commit goes through what changed, not through every resource (onepluspad-2pro-macos#1097). Freed memory waits only for the jobs that may use it, so it comes back while another queue is held up.
- **Mathematical functions**: remainders, divisions and `sinpi` and `cospi` of large numbers follow the standard, in part by @cyq1017; `tanh` keeps NaN, `nextafter` works, and functions that call each other under conditions that exclude one another compile, by @Celestite-lu.
- **Compiler**: calls between libraries match signatures by structure and take variable arguments, globals of dynamic libraries are found before the functions that use them, reads outside a cube texture return zero, and the strides of large tensors and small negative indices are right, by @cyq1017.
- **Tile shaders** work in passes of several layers and samples and with the packed formats of 16 bits; draws behind a dispatch in a pass no longer lose their state.
- **Kernel**: a large submission with many signals is no longer refused, by @cyq1017; mapping a large surface again checks the page tables once, by @John962-65.

## 1.1.0

2026-12-30

The shader compiler accepts more code, large shaders compile faster, and bfloat results are rounded in their own format.

- **Compiler**: LLVM's own atomic instructions, memory fills whose length is an argument of the function, and texture samples that end at the LOD or the bias. For a function it does not support, the system's log says which one and why.
- **Compile time**: large shaders with many branches, loops and values compile faster and in less memory. A shader with 5,000 branches went from 79 to 10 seconds in ir3 on a computer, and large shaders that run out of registers take up to 42% less memory there. By @wuyi-levard.
- **bfloat and half**: bfloat arithmetic and comparisons are no longer done as half, and the remainder of two halves is rounded only once it is exact, by @Celestite-lu; `round` keeps negative zero, by @John962-65.
- **Picture**: the compositor's frames have ten bits a colour, for smoother gradients, by @stmtc233; the display driver in the kernel has to support it. A frame is presented by the queue's thread after its command buffer is committed, and the committing thread no longer waits for it.
- **Tests**: thanks to @John962-65 for better checks of the compiler and the backend.

## 1.0.0

2026-12-28

The first version: a complete driver that runs Apple's Metal natively on Qualcomm Adreno GPUs, with the user-space driver, the shader compiler and the scheduling core for the kernel.

- **Metal 3 and Metal 4**: hardware ray tracing, mesh shaders, tile shaders, sparse resources, function pointers and the machine learning encoder; 99.87% of the shaders that come with the system compile.
- **Performance**: about 4,500 in MotionMark 1.3.1; 32 microseconds to submit a job and wait for it to finish.
- **Graphics and compute**: OpenGL, OpenCL, WebGPU, PyTorch, MLX and llama.cpp all work.
- **Porting**: every Snapdragon 8 Elite device uses the same driver bundle, and a new one only needs its firmware and glue code; see the [porting guide](docs/PORTING.en.md).
