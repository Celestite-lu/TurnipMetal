<!-- SPDX-License-Identifier: BSD-2-Clause-Patent -->
# Changelog

[中文](CHANGELOG.md)

## 1.3.0

2027-01-02

Reports the GPU families Apple 4 to Apple 7 and Metal 3. MetalFX upscales over time, and more of the system uses the code written for Apple's GPUs.

- **Capabilities**: Apple4 to Apple7, Metal3 and MacCatalyst1 and 2 are reported, in part by @wuyi-levard. Programs that use Metal 4 get a residency set from their layer, Metal Performance Shaders and Core Image choose newer shaders, llama.cpp multiplies matrices on the GPU, and the MoltenVK in Mac Catalyst applications makes its pipelines. What is not there yet returns an error that says so; see the [table of Metal features](docs/COVERAGE.en.md).
- **MetalFX** has its temporal upscaling, in part by @wuyi-levard: 5.6 ms a frame from 1696x1200 to 3392x2400. Its frame interpolation is not for use yet: it shows the later frame and takes 260 ms, so leave it off in games for now.
- **Textures**: the system writes the levels of its variable blur from a compute shader, a block at a time, and each arrives; a write to a texture that is only read is dropped. Copies match levels by width, height and depth, and the CPU can read and write textures with rows of any stride, by @cyq1017. The small levels of a sparse texture that share a row of tiles can be updated through any of them and through any view, in part by @ydog0654.
- **Pictures**: a pass that replaces all of a surface with an extended range no longer converts what was in it before. Programs written with Flutter draw each frame so where they show wide colors: 2.9 ms of the GPU in place of 5.3.
- **Indirect command buffers** in which shaders may choose pipelines no longer have every command read back when they are executed, in part by @scmmm.
- **Compiler**: `simd_shuffle` from a constant lane is one instruction in place of a loop, by @chentairan. A dynamic library and a program may have internal functions of the same name, resource pointers may meet after a branch, a part of a resource array can be copied, reads past the end of a cube are zero, and a ray query that missed no longer reads an instance, by @cyq1017. The descriptor of a level that a function works out is no longer read ahead of the write, which ends the GPU page faults of the system's blur (#89).
- **Tile functions** may be fragment functions, and an imageblock with a layout of its own may share the memory of the color attachments, by @wuyi-levard. Colors drawn behind a tile function no longer follow the encoder's attachment map, by @wuyi-levard too; memory of the tile alone is asked for again after it could not be had, in part by @stmtc233.
- **Shared events** are the system's own, so IOSurface can wait for them, and a Metal 4 program no longer leaves an error in the system's log with every frame, by @wuyi-levard.
- **Atomic operations** keep the memory order that a shader asks for.
- **Compiler**: `simd_shuffle` from a constant lane is one instruction in place of a loop, by @chentairan. `madsat` takes integers of 64 bits, a dynamic library and a program may have internal functions of the same name, resource pointers may meet after a branch, a part of a resource array can be copied, reads past the end of a cube are zero, and a ray query that missed no longer reads an instance, by @cyq1017. The descriptor of a level that a function works out is no longer read ahead of the write, which ends the GPU page faults of the system's blur (#89).
- **Compile time**: shaders with a large `switch` in a loop compile faster and in less memory, to the same code. One with 800 cases went from 11.3 to 3.4 seconds on a computer, and from 2.1 GB to 210 MB.
- **Tile functions**: colors drawn behind a tile function no longer follow the encoder's attachment map, by @wuyi-levard; memory of the tile alone is asked for again after it could not be had, in part by @stmtc233.
- **Queues and samplers**: a closed queue goes as soon as its jobs are done, and object and mesh functions have linked functions of their own, by @cyq1017.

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
