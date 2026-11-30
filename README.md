# AI-Automation

基于 [Dagu](https://github.com/dagucloud/dagu) 二次开发的工作流编排引擎：单二进制、内置 Web UI、不依赖外部数据库或消息中间件。

[English 全文](./README.en.md) · [中文全文](./docs/zh-CN/project-overview.md) · [中文文档索引](./docs/zh-CN/README.md)

## 技术栈

| 层 | 技术 | 版本 |
| --- | --- | --- |
| 后端 | Go | 1.27 |
| 前端 | React + TypeScript + Webpack | 19 / 5.8 |
| 包管理 | pnpm | 10.13 |
| 部署 | Docker、Helm Chart | Chart 2.0.10 |
| 状态存储 | 文件系统（无数据库） | — |

## 文档职责

| 文件 | 职责 |
| --- | --- |
| `README.md` | 项目门面：技术栈、运行入口、目录概览 |
| `SKILL.md` | 可重复执行的实操命令 |
| `CLAUDE.md` / `AGENTS.md` | 架构边界与专属规则，两份逐字节一致 |
| `CHANGELOG.md` | 用户与运维可见的变更记录 |
| `prd.md` | 业务目标与验收口径，仅人工维护 |
| `VERSION` | 前后端唯一版本号来源 |
| `docs/zh-CN/` | 中文技术文档与全文 |

## 运行入口

| 场景 | 命令 | 默认端口 |
| --- | --- | --- |
| 一键启动 | `./run.sh` | 8080 / 8081 |
| 一键停止 | `./stop.sh` | — |
| 后端服务 | `make run-server` | 8080 |
| 前端热重载 | `cd ui && pnpm dev` | 8081 |
| 构建二进制 | `make bin` | — |
| 构建全量 | `make build` | — |
| 后端测试 | `make test` | — |
| 前端测试 | `cd ui && pnpm test` | — |
| 类型检查 | `cd ui && pnpm typecheck` | — |
| 一致性测试 | `make conformance` | — |

端口一览：后端 8080，前端 8081（代理 `/api` 到 8080），调度器健康检查 8090，协调器 gRPC 50055，Worker 健康检查 8092。

## 核心目录

| 目录 | 职责 |
| --- | --- |
| `cmd/` | 二进制入口 |
| `internal/spec/` | 工作流 YAML 解析、归一化与校验 |
| `internal/ir/` | 规范化的 DAG 定义与运行状态 |
| `internal/intake/` | 本地与队列运行准入 |
| `internal/runtime/` | 计划、执行、重试与生命周期 |
| `internal/runtime/builtin/` | 内置执行器实现 |
| `internal/persis/` | 持久化契约与文件后端适配 |
| `internal/service/frontend/` | HTTP API、SSE、MCP 与内嵌 UI 资源 |
| `internal/service/scheduler/` | 调度、队列与运行派发 |
| `internal/service/coordinator/` | 分布式执行协调器 |
| `internal/service/worker/` | 分布式 Worker |
| `ui/` | React + TypeScript 前端 |
| `specs/`、`conformance/` | 行为规范及其黑盒测试 |

## 许可

GNU GPLv3，见 [LICENSE](./LICENSE)。上游归属与商业嵌入说明见 [LICENSING.md](./LICENSING.md)。
