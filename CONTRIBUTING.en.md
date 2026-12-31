<!-- SPDX-License-Identifier: BSD-2-Clause-Patent -->
# Contributing

[中文](CONTRIBUTING.md)

This is the graphics driver of [native macOS on the OnePlus Pad 2 Pro](https://github.com/yzddmr6/onepluspad-2pro-macos), the main repository below. The four questions, the steps before writing code, the design rules, submitting and review are the main repository's and stand only in [its contributing guide](https://github.com/yzddmr6/onepluspad-2pro-macos/blob/dev/CONTRIBUTING.en.md): read that first. This page has only what differs for the graphics driver. Every rule a machine can judge is in `tools/pr-check`: run it before you submit; CI runs the same one on every pull request.

## References

This project runs Apple's Metal natively on Qualcomm's Adreno GPUs, behaving as on a real Mac and using the GPU's own capabilities in full. There are two references:

- **Metal behaviour**: Apple's Metal documentation, shading language specification and feature set tables, and the driver of a real Mac under the same macOS version — what Metal.framework and the system's components call, and the results they expect.
- **Hardware behaviour**: the registers and instructions of Adreno, read through Mesa (Turnip, ir3) and Linux's msm driver. Limits there that are policy are not references; keep only those the hardware's specification requires.

## Before writing code

- **Choose a problem**: prefer the [maintainer issues](https://github.com/yzddmr6/TurnipMetal/issues?q=is%3Aissue+is%3Aopen+author%3Ayzddmr6) whose titles begin with `[Task]`.
- **Reference**: for Metal, the clause of the documentation, the specification or the feature set tables; for the hardware, the Mesa that [`pins/mesa.lock.toml`](pins/mesa.lock.toml) names, with the file and line of the registers, bits, instruction limits and alignments you will use. The compiler's limit on temporary registers is not the number the hardware has.
- **Overlap**: see also [Feature coverage](docs/COVERAGE.en.md) and [Not supported](docs/ARCHITECTURE.en.md#not-supported); what upstream Mesa has already fixed is brought in as the upstream commit.
- **Design first**: a change of one of the three interfaces, `gpu_abi.h`, `shader_abi.h` and `kernel/GpuHardware.h`, starts with a [design issue](.github/ISSUE_TEMPLATE/design.yml) whatever its size.

## Where the design rules lead here

- **Owners**: the chip's parameters are Mesa's, what the kernel needs from the GPU goes through `kernel/GpuHardware.h`, translating shaders is `compiler/`, command streams are `backend/`, Metal's objects are `driver/`; what the kernel, Mesa or Metal.framework already has is not kept a second time. Where `mesa/` has a patch, change that patch. No device is named in this repository, and no application gets a special case.
- **What the driver cannot do** is an error or is not reported as supported; nothing is approximated.
- **Versions**: the kernel part and the driver bundle are released together, with no promise to work with other versions. When a change of `gpu_abi.h` would keep a kernel and a driver built apart from understanding each other, raise `GpuAbiVersion` instead of handling both.

## Testing

- **Host tests** are listed in `tests/host-tests.toml`, see [Testing](docs/TESTING.en.md). A test that needs a GPU is a conformance case, and a new feature, or anything the driver newly reports, has one.
- **On a device**: test only the application or scene your change affects, and state the result before and after it. You can contribute without a device: say that it was not tested on one.
- **A claim to be faster** comes with figures of a real application or scene before and after, several runs each, median and range, and shows that the gain did not cost another metric, such as a shader's instruction count for a shorter compilation.
- **Before a change goes into `dev`**, maintainers run every conformance case and `metal-bench --compare` on a device. It is not merged when a case fails or a line got worse, and the results are posted on the pull request.

## Sources and data

1. **Imported code** keeps its copyright and licence lines, and `NOTICE` names the source. A Mesa patch with somebody else's work has an `Origin:` line with the repository and the commit.
2. **A change of Mesa is a patch** in `mesa/`, listed in `mesa/series`, about one thing, and written so that upstream could take it. The SPDX identifier of a new file is MIT in `kernel/`, `tests/kernel/` and `mesa/`, and BSD-2-Clause-Patent elsewhere.
3. **Never in commits, issues, pull requests or attachments**: Apple's files, such as SDKs, system libraries, shader libraries (metallib) and the AIR taken from them; serial numbers, wireless addresses, per-device calibration and identifiers; credentials, private keys, personal paths and session logs. Scripts that obtain such inputs locally are welcome.
