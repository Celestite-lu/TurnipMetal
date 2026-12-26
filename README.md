<!-- SPDX-License-Identifier: BSD-2-Clause-Patent -->
<div align="center">

# TurnipMetal

**Apple's Metal, running natively on Qualcomm Adreno GPUs**

A complete Metal driver for Adreno: user-space driver, shader compiler and the core of the kernel driver.<br>
The system loads it like any other GPU. The desktop, applications and machine learning frameworks run unchanged.

[中文](README.zh-CN.md) · [Architecture](docs/ARCHITECTURE.md) · [Porting](docs/PORTING.md) · [Building](docs/BUILDING.md) · [Testing](docs/TESTING.md)

</div>

> **Preview**: the driver is under active development. It needs an XNU kernel that implements [`gpu_abi.h`](gpu_abi.h) and cannot be installed on an ordinary Mac.

## Highlights

- **Metal 3 and Metal 4**: both interfaces share one recording layer, so resources, barriers and synchronisation are implemented once.
- **Straight to machine code**: shaders go from Metal's intermediate code (AIR) to Adreno machine code, without SPIR-V and without a translation to Vulkan. Compilation runs in the system's compiler service and fills the system's shader cache.
- **Built on Mesa**: tiled rendering, framebuffer compression and hardware errata come from Mesa's Turnip and ir3, which upstream maintains.
- **Kernel core included**: memory reclaim, timelines across processes, preemption between hardware queues and fair scheduling by GPU time, all independent of the chip. A hardware driver implements a single header.
- **Graphics and compute**: OpenGL, WebGPU, PyTorch, MLX and llama.cpp.
- **Predictable**: what is not supported fails with a clear error and is never silently degraded. User space has no runtime switches.

## Support status

### GPUs and systems

| GPU | Chip | System | Status |
| --- | --- | --- | --- |
| Adreno 830 | Snapdragon 8 Elite (SM8750) | macOS 27 | ✅ OnePlus Pad 2 Pro, in daily use |
| Adreno 830 | Snapdragon 8 Elite (SM8750) | macOS 27 | 🟡 OnePlus 13: builds, port in progress |

Snapdragon 8 Elite devices have the same GPU and can share one driver bundle. The hardware driver of the Adreno 830 is in [onepluspad-2pro-macos](https://github.com/yzddmr6/onepluspad-2pro-macos); a device brings its firmware and a small amount of glue code. See [Porting](docs/PORTING.md).

### Features

| Feature | Status | Notes |
| --- | :---: | --- |
| Rendering, compute, copies | ✅ | The GPU can write draws into indirect command buffers |
| Metal 4 | 🟡 | Queues, argument tables, compiler, barriers, timestamps; no tensors or texture view pools yet |
| Tessellation, multisampling, programmable blending | ✅ | |
| SIMD-group matrices, barycentric coordinates | ✅ | |
| OpenGL | ✅ | Through the system's own renderer |
| Ray tracing, mesh shaders | ❌ | Planned |
| Sparse resources, function pointers, dynamic libraries | ❌ | Planned |
| Tile shaders | ❌ | |

The driver reports the GPU families Apple 1–3, Mac 1–2, Common 1–3 and Metal 4.

## Performance

OnePlus Pad 2 Pro, default settings, one version of the system and the driver:

| Measurement | Result |
| --- | ---: |
| Scrolling a web page | 115 fps (120 Hz display) |
| MotionMark 1.3.1 (Safari) | 3,471 |
| Submitting a job and waiting for it | 24 µs |
| First use of the GPU by an application | 20 ms |
| MLX, Qwen3 0.6B (4-bit) | 75 tokens/s |
| MLX single-precision matrix multiplication, 2048 × 2048 | 286 GFLOPS |

[Testing](docs/TESTING.md) describes how these are measured.

## Architecture

```mermaid
flowchart TB
    subgraph app["Application process"]
        framework["Metal.framework (system)"] --> driver["driver<br/>Metal's rules"]
        driver --> backend["backend<br/>Adreno's rules, with Mesa's Turnip"]
    end
    subgraph service["The system's Metal compiler service"]
        compiler["compiler<br/>AIR → NIR → machine code"]
    end
    subgraph kernel["XNU kernel"]
        core["kernel<br/>memory, timelines, scheduling"]
        chip["hardware driver (from the system project)<br/>power, rings, recovery"]
        core -- "GpuHardware.h" --> chip
    end
    framework -- "shaders not in the cache" --> compiler
    compiler -- "shader_abi.h" --> driver
    backend -- "gpu_abi.h" --> core
    chip --> hw["Adreno"]
```

Three principles:

1. **One owner for each fact.** Only the kernel decides when memory can be reclaimed; one header defines the state that affects machine code.
2. **Nothing is rewritten that the system or upstream already has.** Command buffer state, reflection and caching belong to Metal.framework, hardware details to Mesa.
3. **A difference lives in one place.** Another chip, system or device each has its place; the rest of the code does not need to know.

| Directory | Responsibility |
| --- | --- |
| `gpu_abi.h`, `shader_abi.h` | The two interfaces: user space and kernel, compiler and driver |
| `driver/` | Metal's objects: resources, encoders, pipelines, barriers |
| `backend/` | Turns what is to be drawn into Adreno commands |
| `compiler/` | Compiles shaders |
| `mesa/` | Patches to Mesa |
| `kernel/` | Memory, timelines, scheduling; `GpuHardware.h` states what it needs of the hardware |

## Compared with other approaches

| | Translation to Vulkan | Own command streams | TurnipMetal |
| --- | --- | --- | --- |
| Examples | [AdrenoMetal](https://github.com/UniXNU/AdrenoMetal) | [NativeMetal](https://github.com/UniXNU/NativeMetal) | |
| Shaders | AIR → SPIR-V → NIR | AIR → NIR, own parser and optimiser | AIR → NIR, parsed by upstream LLVM |
| Compiled in | The application | The application | The system's compiler service |
| Hardware details | Turnip, behind a translation layer | Own implementation | Turnip, called directly |
| Command buffers, reflection, cache | Own | Own | The system's |
| User-space code | about 54,000 lines | about 179,000 lines | about 16,000 lines |
| Submitting a job and waiting for it | 204 µs | 67 µs | 24 µs |
| Best for | Supporting a new GPU quickly | Games with thousands of draws per frame | A complete desktop system, maintained for the long term |

All measured on the same tablet. [Architecture](docs/ARCHITECTURE.md) names the commits and conditions.

## Using it

- **OnePlus Pad 2 Pro**: install [onepluspad-2pro-macos](https://github.com/yzddmr6/onepluspad-2pro-macos), which includes the driver.
- **Another device or system**: start with the [porting guide](docs/PORTING.md).

| Port to | What it takes |
| --- | --- |
| Another Snapdragon 8 Elite device | The existing hardware driver, with the device's firmware and glue code; no change to TurnipMetal |
| Another Adreno | A hardware driver that implements `kernel/GpuHardware.h`; Mesa handles the differences in shaders and command streams |
| Another Apple system | A kernel that implements `gpu_abi.h`, for which `kernel/` can be used as it is |

## Building

```bash
tools/build            # makes build/TurnipMetal.bundle
tools/test             # every test that needs no device
```

Builds on Linux with the toolchain in a container; the macOS SDK has to be taken from Xcode. Each [release](../../releases) carries the bundle that passed the full test run on hardware.

## Contributing

Ports to new devices, chips and systems are welcome. Please read [Contributing](CONTRIBUTING.md) first: the core knows no particular device, and a feature that is claimed needs results from hardware.

## Acknowledgements

TurnipMetal builds on:

- [Mesa](https://mesa3d.org/) and freedreno, whose Turnip and ir3 do the hardest part;
- [LLVM](https://llvm.org/), which reads Metal's intermediate code;
- [ArmSmmu4K](https://github.com/UniXNU/ArmSmmu4K) by UniXNU: page tables;
- [Adreno830](https://github.com/Shad0w23333/Adreno830) by Shad0w23333, the hardware driver that the kernel core grew on;
- Leo Zhang, HuJK, Thxsry, Snapintosh and all contributors.

Related: [AetherMetal](https://github.com/AristraHane/AetherMetal) brings TurnipMetal to iOS 27 and the Adreno 840.

[NOTICE](NOTICE) has the full list.

## License

[BSD-2-Clause-Patent](LICENSE). `kernel/` and the patches to Mesa are MIT; the SPDX line of each file decides.

Not affiliated with Apple, Qualcomm or the Mesa project. Metal, macOS and iOS are trademarks of Apple Inc.; Adreno and Snapdragon are trademarks of Qualcomm.
