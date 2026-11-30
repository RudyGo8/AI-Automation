# Dagu 中文文档

本目录是 AI-Automation 项目的简体中文文档。项目入口见仓库根目录的 [README.md](../../README.md)，英文原版见 [README.en.md](../../README.en.md)。

## 文档约定

- 英文原文保留在原路径不动，中文译文集中放在本目录，层级与原文一一对应。例如 `charts/dagu/README.md` 对应 `docs/zh-CN/charts/dagu/README.md`。
- 仓库根目录的 `README.md` 为 80 行以内的中文门面，中文全文在 `project-overview.md`，英文原版保留在 `README.en.md`。
- 译文中的相对链接指向仓库内的真实文件，不复制图片与示例资源。
- 不翻译：命令、参数、文件路径、URL、配置字段名、环境变量名、变量名、代码块内容。

## 文档索引

### 项目入口

| 文档 | 说明 |
| --- | --- |
| [README.md](../../README.md) | 项目门面：技术栈、文档职责、运行入口、目录概览 |
| [README.en.md](../../README.en.md) | 英文原版 README，含完整英文正文 |
| [project-overview.md](project-overview.md) | 项目全文：安装、示例、CLI、环境变量、部署 |
| [SKILL.md](../../SKILL.md) | 可重复执行的实操命令 |
| [AGENTS.md](../../AGENTS.md) / [CLAUDE.md](../../CLAUDE.md) | 架构边界与专属规则，两份逐字节一致 |
| [CHANGELOG.md](../../CHANGELOG.md) | 用户与运维可见的变更记录 |

### 架构与开发

| 文档 | 说明 |
| --- | --- |
| [ARCHITECTURE.md](ARCHITECTURE.md) | 仓库分层与包职责速览 |
| [CONTRIBUTING.md](CONTRIBUTING.md) | 贡献流程与代码规范 |
| [ui/README.md](ui/README.md) | 前端开发与构建 |

### 工作流配置

| 文档 | 说明 |
| --- | --- |
| [README_SCHEMA.md](README_SCHEMA.md) | 工作流 YAML 字段参考 |
| [SCHEMA_MIGRATION.md](SCHEMA_MIGRATION.md) | Schema v1 到 v2 的迁移指南 |

### 部署与运维

| 文档 | 说明 |
| --- | --- |
| [deploy/docker/README.md](deploy/docker/README.md) | Docker 部署 |
| [deploy/k8s/README.md](deploy/k8s/README.md) | Kubernetes 部署 |
| [charts/dagu/README.md](charts/dagu/README.md) | Helm Chart 配置参考 |
| [charts/dagu/PROXY_AUTH.md](charts/dagu/PROXY_AUTH.md) | 反向代理认证（oauth2-proxy）配置 |
| [charts/dagu/RELEASE.md](charts/dagu/RELEASE.md) | Chart 发布说明 |
| [charts/dagu/RELEASING.md](charts/dagu/RELEASING.md) | Chart 发布流程 |

### 安装与示例

| 文档 | 说明 |
| --- | --- |
| [npm/README.md](npm/README.md) | npm 分发包说明 |
| [npm/dagu/README.md](npm/dagu/README.md) | npm 主包说明 |
| [examples/embedded/README.md](examples/embedded/README.md) | 内嵌 Go API 示例 |
| [examples/workspace-demo/README.md](examples/workspace-demo/README.md) | 工作区演示示例 |

npm 平台包说明文档与主包结构相同：

- [dagu-darwin-arm64](npm/dagu-darwin-arm64/README.md)
- [dagu-linux-armv7](npm/dagu-linux-armv7/README.md)
- [dagu-linux-ppc64](npm/dagu-linux-ppc64/README.md)
- [dagu-linux-s390x](npm/dagu-linux-s390x/README.md)
- [dagu-linux-x64](npm/dagu-linux-x64/README.md)
- [dagu-win32-arm64](npm/dagu-win32-arm64/README.md)
- [dagu-win32-x64](npm/dagu-win32-x64/README.md)

## 未翻译的内容

| 目录 / 文件 | 原因 |
| --- | --- |
| `specs/` | 数据面行为的规范性契约，由上游维护，供实现与一致性测试比对 |
| `rfcs/` | 上游历史设计提案 |
| `skills/` | 经 `skills/embed.go` 编译进二进制，属 Agent 运行时内容 |
| `AGENTS.md`、`ui/AGENTS.md` | Agent 行为约束，改动会影响工具链行为 |
| `LICENSE`、`LICENSING.md` | 保留原始许可证与法律文本 |
| `CODE_OF_CONDUCT.md`、`SECURITY.md` | 上游治理文档 |
| `api/v1/api.yaml` | OpenAPI 源文件，用于生成服务端类型 |

## 术语表

| 英文 | 中文 | 说明 |
| --- | --- | --- |
| DAG | DAG | 有向无环图，不译 |
| Sub-DAG | 子 DAG | |
| workflow | 工作流 | |
| step | 步骤 | |
| run | 运行 | 名词，指一次 DAG 运行 |
| executor | 执行器 | |
| scheduler | 调度器 | |
| coordinator | 协调器 | |
| worker | Worker | 保留英文 |
| queue | 队列 | |
| retry | 重试 | |
| precondition | 前置条件 | |
| human task | 人工任务 | |
| artifact | 产物 | |
| trigger | 触发器 | |
| webhook | Webhook | 保留英文 |
| catch-up | 补跑 | |
| overlap policy | 重叠策略 | |
| action | Action | Dagu Action 为产品概念，保留英文 |

## 维护规范

1. 上游英文文档变更后，同步修改对应的中文副本，保持标题层级、章节数量、代码块与表格结构一一对应。
2. 不直接修改英文原文。仓库根目录 `README.md` 是唯一例外：它承载中文门面，中文全文在 `docs/zh-CN/project-overview.md`，英文原版保存在 `README.en.md`。
3. 新增译文时，路径必须为 `docs/zh-CN/<英文原文相对路径>`，便于定位与同步。
4. 相对链接分两类处理：指向未翻译的真实文件时，按译文所在目录的深度加回根前缀（如 `../../../../charts/dagu/examples/`）；指向已翻译文档时，使用副本之间的相对路径。
5. 代码块、命令、字段名、配置键保持英文原样；标题层级与表格分隔行不可改动。
6. 术语以本文术语表为准，新增术语先补充到表中再使用。
