<!-- SPDX-License-Identifier: BSD-2-Clause-Patent -->
# 参与贡献

[English](CONTRIBUTING.md)

欢迎移植到新的设备、芯片和系统，欢迎补充 Metal 的功能、修复问题和提供实测数据。改动两份接口（`gpu_abi.h`、`shader_abi.h`）或 `kernel/GpuHardware.h` 之前，请先开 issue。

## 改动要守住什么

1. **在问题开始的地方修。** 写明改动让我们符合哪条文档、哪个寄存器或 Mesa 的哪一行。加延时、加重试、为某个应用开特例，都不算修复。
2. **每个事实只由一处掌管。** 内核、Mesa 或 Metal.framework 已经知道的，不另存一份。
3. **核心不认识具体设备。** 这个仓库里不出现机型。芯片对内核的要求走 `kernel/GpuHardware.h`，Mesa 掌握的芯片知识留在 Mesa。
4. **不支持就报错。** 驱动不会声称支持某个功能却只做近似，也没有运行时开关。
5. **对 Mesa 的改动是补丁**：放在 `mesa/`，列进 `mesa/series`，要小，写法以上游能接收为准。含有他人成果的补丁用 `Origin:` 一行写明仓库和提交。
6. **代码最少。** 改动之后用不到的代码一并删掉。注释只写代码说不清的：为什么这样做，数字从哪里来。

## 改动要带上什么

- 一个没有这次改动就会失败的测试：放在 `tests/`；需要 GPU 的写成一致性用例。
- 新功能，或驱动新声称支持的内容，附上一致性程序的真机结果，写明设备和系统版本。涉及性能的，附上用同样方法测得的前后数据。
- `gpu_abi.h` 的改动如果会让分别编译的内核和驱动无法互相理解，就提高 `GpuAbiVersion`。
- 文档描述的行为变了，两种语言的文档都要改。

## 提交 PR 之前

```bash
tools/build
tools/test
```

需要的条件见[构建](docs/BUILDING.zh-CN.md)和[测试](docs/TESTING.zh-CN.md)。PR 提交到 `main`。一个提交只做一件事，标题写成 `area: summary`，例如 `driver: textures without the read usage can be sampled`，正文写原因。请在 PR 里说明测了什么、在哪台设备上测的，以及是否有一部分由 AI 编写。

新文件要有 SPDX 行：`kernel/`、`tests/kernel/` 和 `mesa/` 用 MIT，其他用 BSD-2-Clause-Patent。引入的文件保留原有的版权和许可行，并在 `NOTICE` 写明来源。Apple 的文件，例如 SDK、系统库和着色器库，不能放进仓库、issue 或 PR。
