# 为 Dagu 贡献

感谢你考虑帮助改进 Dagu！我们欢迎来自互联网上任何人的贡献。

在做出第一个有用的改动之前，你不需要理解整个仓库。

## 最初的 15 分钟

1. Fork 仓库并在本地克隆。
2. 挑选一个小的 issue，然后在上面评论以认领该工作。如果你有疑问，或卡住 20 分钟，请使用 [Discord 服务器](https://discord.gg/gpahPUjGRk)；这是预料之中的情况。
3. 选择最接近你所做改动的方向：

| 方向 | 从何处开始 | 第一个检查 |
| --- | --- | --- |
| 文档 / 示例 | 一个 Markdown 文件或 `examples/` | 无需构建；如果手边有二进制，用 `dagu validate` 校验改动过的 DAG |
| UI | `ui/` | 用 `make run-server` 启动后端，然后运行 `cd ui && pnpm install && pnpm dev` |
| 单个执行器 | `internal/runtime/builtin/EXECUTOR_PACKAGE` | `make test TEST_TARGET=./internal/runtime/builtin/EXECUTOR_PACKAGE`（将 `EXECUTOR_PACKAGE` 替换为包名） |
| API / CLI | `internal/service/frontend/api/v1` 或 `internal/cmd` | `make test TEST_TARGET=./internal/service/frontend/api/v1` 或对应的包 |

对于第一个 PR，只改动该 issue 所需的文件。在提交聚焦的 PR 之前，你不需要了解每个包或运行完整的测试套件。

## 如何贡献

我们欢迎各种形式的贡献，包括：

- 通过回答问题和提供支持来帮助其他用户
- 提出新特性或改进建议
- 改进文档和示例，或提供用例
- 重构代码以提升可读性和可维护性
- 修复缺陷或补充缺失的测试
- 基于 issue 讨论添加新特性
- 审阅 PR 并提供反馈

## 开发

前置条件取决于你的方向：

- [Go（最新稳定版）](https://go.dev/doc/install)，用于 Go 和后端改动。
- [Node.js（最新稳定版）](https://nodejs.org/en/download/) 和 [pnpm](https://pnpm.io/installation)，用于 UI 改动。
- UI 开发流程同样需要 Go，因为启动后端时会构建它。
- 仅文档改动不需要 Go 工具链。

### Nix

如果你使用 [Nix](https://nixos.org/download/)，flake 会提供 Go、Node.js、pnpm、make 以及 Makefile 调用的宿主工具：

```bash
nix develop
```

Makefile 会自行把 Go 工具和 `protoc` 安装到 `.local` 中。仅由镜像和 keepalive 目标使用的 Docker 和 Zig 不包含在内。

构建前端资源：

```bash
make ui
```

构建二进制：

```bash
make bin
```

## 运行测试

先运行最小范围的相关检查。对于第一个代码改动，通过 `TEST_TARGET` 传入你改动过的 Go 包：

```bash
make test TEST_TARGET=./path/to/changed/package
```

UI 改动：

```bash
cd ui
pnpm install
pnpm test
```

仅文档和仅示例的改动不需要 Go 测试。如果示例改动了 DAG，在有 `dagu` 二进制时可用它进行校验。

完整的仓库检查主要面向 CI 和维护者。条件允许时可在本地运行：

```bash
make lint
make test
```

运行带代码覆盖率分析的测试：

```bash
make test-coverage
```

改动 Go 文件后，运行 `make fmt`，并在提交 PR 前检查 diff。



## 前端

在 8080 端口启动后端服务：

```bash
make run-server
```

启动开发服务器：

```bash
cd ui
pnpm install
pnpm dev
```

访问 [http://localhost:8081](http://localhost:8081) 查看热重载的前端。

### 代码规范

- 为任何新功能编写单元测试
- 力求新代码有良好的测试覆盖率
- 测试错误条件和边界情况

### Pull Request

提交前：

- [ ] 最小范围的相关测试或校验命令通过
- [ ] 条件允许时，Go 改动的 `make lint` 通过
- [ ] 行为变化时新代码包含测试
- [ ] 如适用，已更新文档
- [ ] 提交信息遵循 [Go 提交信息指南](https://go.dev/wiki/CommitMessage)

### 审阅流程

- 所有 PR 都由[维护者](https://github.com/dagucloud/dagu/graphs/contributors)审阅。
- 鼓励社区成员参与审阅并提供反馈。
- CI 在每次推送时运行 lint 以及 Linux 单元测试和集成测试。Windows、一致性测试和 E2E 检查在维护者添加 `full-ci` 标签后运行，通常在审阅之后。当 PR 改动仅为 Windows 构建的 Go 代码，或带有 `windows-ci` 标签时，也会运行 Windows 测试。草稿 PR 不运行任何检查。

## Issue

### 缺陷报告

报告缺陷时，请包含：

- 操作系统及版本
- 复现问题的步骤（示例 DAG yaml 会非常有帮助）
- 预期行为
- 实际行为
- 相关日志或错误信息

### 特性请求

请求特性时，请说明：

- 清晰描述该特性及其用例
- 说明它为何有价值
- 考虑向后兼容
- 尽可能提供示例

## 许可证

向 Dagu 贡献即表示你同意你的贡献按 **GNU General Public License v3.0** 授权。
