<!-- SPDX-License-Identifier: BSD-2-Clause-Patent -->
# Contributing

[中文](CONTRIBUTING.md)

Ports to devices, chips and systems, new features of Metal, fixes and measurements are welcome. For anything that changes one of the two interfaces (`gpu_abi.h`, `shader_abi.h`) or `kernel/GpuHardware.h`, open an issue first.

## What a change has to keep

1. **A fault is fixed where it begins.** Name the documented behaviour, the register or the line of Mesa that the change makes us match. A delay, a retry or a special case for one application is not a fix.
2. **One owner for each fact.** Do not keep a copy of what the kernel, Mesa or Metal.framework already knows.
3. **The core knows no device.** Nothing in this repository names a board. What a chip needs of the kernel goes through `kernel/GpuHardware.h`, and what Mesa knows about chips stays in Mesa.
4. **What is not supported fails.** The driver never claims a feature and approximates it, and has no switches at run time.
5. **A change of Mesa is a patch** in `mesa/`, listed in `mesa/series`, small, and written so that upstream could take it. A patch with somebody else's work has an `Origin:` line with the repository and the commit.
6. **The least code.** Delete what a change makes useless. A comment says what the code cannot: why, and where a number comes from.

## What a change brings

- A test that fails without it: in `tests/`, or a conformance case when it takes a GPU.
- For a feature, or anything the driver newly reports, the result of the conformance program on hardware, with the device and the version of the system. For speed, the figures before and after, measured the same way.
- When `gpu_abi.h` changes in a way that a kernel and a driver built apart would not both understand, a higher `GpuAbiVersion`.
- Documentation in both languages when the behaviour it describes changes.

## Before the pull request

```bash
tools/build
tools/test
```

[Building](docs/BUILDING.en.md) and [Testing](docs/TESTING.en.md) say what they need. Pull requests go to `main`. One commit does one thing; its subject is `area: summary`, such as `driver: textures without the read usage can be sampled`, and its body says why. Say in the pull request what you tested, on which device, and whether an AI wrote part of it.

A new file has an SPDX line: MIT in `kernel/`, `tests/kernel/` and `mesa/`, BSD-2-Clause-Patent elsewhere. Imported files keep their own copyright and licence lines, and `NOTICE` names the source. Apple's files, such as SDKs, system libraries or shader libraries, never go into the repository, an issue or a pull request.
