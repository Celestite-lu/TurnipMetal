<!-- SPDX-License-Identifier: BSD-2-Clause-Patent -->
# Guidance for coding agents

For AI agents preparing a change on behalf of a contributor. The main repository's [CONTRIBUTING.en.md](https://github.com/yzddmr6/onepluspad-2pro-macos/blob/dev/CONTRIBUTING.en.md) is the sole authority for engineering standards and rules, and [CONTRIBUTING.en.md](CONTRIBUTING.en.md) adds what differs for the graphics driver (Chinese: [CONTRIBUTING.md](CONTRIBUTING.md)); this file does not restate them. The workflow is the main repository's [AGENTS.md](https://github.com/yzddmr6/onepluspad-2pro-macos/blob/dev/AGENTS.md), with these differences:

- Read [docs/ARCHITECTURE.en.md](docs/ARCHITECTURE.en.md) of this repository, and look for overlap in its pull requests and issues.
- A change of `gpu_abi.h`, `shader_abi.h` or `kernel/GpuHardware.h`, or one that relaxes the isolation between processes, needs a [design issue](.github/ISSUE_TEMPLATE/design.yml) first.
- Never write results of `metal-conformance` or `metal-bench` that were not measured. Never touch a device on your own: run device commands only when the contributor explicitly asks, and only against the device they named.
