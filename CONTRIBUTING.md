<!-- SPDX-License-Identifier: BSD-2-Clause-Patent -->
# 参与贡献

[English](CONTRIBUTING.en.md)

本项目是[一加平板 2 Pro 原生 macOS](https://github.com/yzddmr6/onepluspad-2pro-macos)（下称主仓库）的图形驱动。四个问题、动手之前的步骤、设计规则、提交与审查都和主仓库相同，只写在[主仓库的贡献指南](https://github.com/yzddmr6/onepluspad-2pro-macos/blob/dev/CONTRIBUTING.md)里，请先读它；本文只写图形驱动不同的地方。机器能判断的规则在 `tools/pr-check` 里：提交前跑一次，CI 对每个 PR 跑的是同一个。

## 参照

本项目让 Apple 的 Metal 原生运行在高通 Adreno GPU 上，表现与真 Mac 一致，并发挥出这块 GPU 本身的能力。参照有两个：

- **Metal 行为**：Apple 的 Metal 文档、着色语言规范和功能集表，以及同版本 macOS 下真 Mac 的驱动——Metal.framework 和系统组件调用什么、期待什么结果。
- **硬件行为**：Adreno 的寄存器与指令，以 Mesa（Turnip、ir3）和 Linux 的 msm 驱动作为可读说明。它们里面属于策略的限制不是参照；只保留硬件规格要求的限制。

## 动手之前

- **选题**：优先做标题以 `[Task]` 开头的[维护者 issue](https://github.com/yzddmr6/TurnipMetal/issues?q=is%3Aissue+is%3Aopen+author%3Ayzddmr6)。
- **参照**：Metal 行为找到文档、规范或功能集表中的条款；硬件行为读 [`pins/mesa.lock.toml`](pins/mesa.lock.toml) 所锁定的 Mesa，为要用到的寄存器、位、指令限制和对齐记下文件与行号。编译器的临时寄存器上限不是硬件的寄存器总数。
- **查重叠**：另看[功能覆盖](docs/COVERAGE.md)和[目前不支持](docs/ARCHITECTURE.md#目前不支持)；Mesa 上游已经修好的，把上游的提交带进来。
- **先谈设计**：改动 `gpu_abi.h`、`shader_abi.h` 或 `kernel/GpuHardware.h` 这三份接口的，不论大小都先开[设计 issue](.github/ISSUE_TEMPLATE/design.yml)。

## 设计规则在本仓库的落点

- **归属**：芯片的参数归 Mesa，内核对 GPU 的要求走 `kernel/GpuHardware.h`，着色器的翻译归 `compiler/`，命令流归 `backend/`，Metal 的对象归 `driver/`；内核、Mesa 或 Metal.framework 已经掌握的，不另存一份。`mesa/` 里已有补丁的，改那份补丁。这个仓库里不出现机型，也不为单个应用写特例。
- **做不到的功能**：报错或不声称支持，不用近似结果代替。
- **版本**：内核部分与驱动包一起发布，不承诺与其他版本混用。`gpu_abi.h` 的改动如果会让分别编译的内核和驱动无法互相理解，就提高 `GpuAbiVersion`，不写两套处理。

## 测试

- **主机测试**登记在 `tests/host-tests.toml`，见[测试](docs/TESTING.md)。需要 GPU 的测试写成一致性用例；新增的功能和驱动新声称支持的内容，要有对应的用例。
- **真机**：只测改动涉及的应用或场景，写明改动前后各是什么结果。没有设备也可以提交，写明没有上机。
- **说变快的**给出实际应用或场景的前后数据，每组几次，写中位数和范围，并说明没有以别的指标为代价，例如降低编译时间时报告着色器的指令数。
- **合入 `dev` 之前**，维护者在设备上跑全部一致性用例和 `metal-bench --compare`，有一项不过或一行变差就不合入，结果贴回 PR。

## 来源与数据

1. **导入的代码**保留原有的版权和许可行，并在 `NOTICE` 写明来源。含有他人成果的 Mesa 补丁用 `Origin:` 一行写明仓库和提交。
2. **对 Mesa 的改动是补丁**：放在 `mesa/`，列进 `mesa/series`，每份只做一件事，写法以上游能接收为准。新文件的 SPDX 标识：`kernel/`、`tests/kernel/` 和 `mesa/` 用 MIT，其他用 BSD-2-Clause-Patent。
3. **不得出现在提交、issue、PR 或附件里的东西**：Apple 的文件，例如 SDK、系统库、着色器库（metallib）和从中取出的 AIR；序列号、无线地址、每台设备的校准和设备标识；凭据、私钥、个人路径、会话日志。欢迎提交在本地取得这些输入的脚本。
