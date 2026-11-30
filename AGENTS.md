# AI-Automation 项目规则

本文件与 `CLAUDE.md` 逐字节一致，只写本项目特有的架构边界与规则；通用工程约束见全局 CLAUDE.md。

## 架构地图

```text
YAML → spec → ir → intake → runtime → executor
                    │                      │
                    └────── persis ────────┘
                              │
                     service/frontend → ui/
```

单个二进制承载 CLI、Server、Scheduler、Coordinator、Worker。启动哪些角色、在何处启动，构成 README 中的三种部署拓扑。

## 模块边界

| 包 | 职责 | 禁止 |
| --- | --- | --- |
| `internal/spec/` | YAML 解码、归一化、校验 | 引入 runtime 或 persis |
| `internal/ir/` | 规范 DAG 定义与持久化运行状态 | 依赖 service 层 |
| `internal/intake/` | 本地与队列运行准入 | 直接执行步骤 |
| `internal/runtime/` | 计划、执行、重试、生命周期 | 直接处理 HTTP |
| `internal/runtime/builtin/` | 内置执行器 | 反向依赖 runtime 调度 |
| `internal/persis/` | 持久化契约与文件适配 | import `internal/service/*` |
| `internal/cmn/` | 通用工具 | 依赖任何业务域 |
| `internal/service/frontend/` | HTTP、SSE、MCP、内嵌 UI | 绕过 runtime 执行 |
| `internal/service/scheduler/` | 调度、队列、派发 | 本地执行步骤 |
| `internal/service/coordinator/` | gRPC 协调 | 直接改写运行状态 |
| `internal/service/worker/` | 分布式执行 | 内嵌调度逻辑 |

依赖方向单向：`spec → ir → intake → runtime → executor`。`persis` 被各层引用，但不得反向引用 `service`；`cmn` 保持域无关。新增跨层调用前先确认方向。

## 持久化规则

本项目**没有数据库**，不使用 ORM、迁移框架或外部消息中间件，运行状态全部落在文件系统。

- 运行状态按运行存储（`dag.json` 等）；日志按运行、按步骤分别捕获 stdout 与 stderr。
- DAG 与运行均通过索引读取，禁止在请求或 tick 路径上遍历运行目录。
- 目录由 `DAGU_DATA_DIR`、`DAGU_LOG_DIR`、`DAGU_DAG_RUN_WORK_DIR` 等配置决定，不得在代码里写死绝对路径。
- 共享运行目录的进程必须使用同一工作根（`dag_run_work_dir`），否则同一次运行会落在不同目录。
- Windows 上的文件读取、重命名、删除必须走 `internal/cmn/fileutil`，它会在文件被短暂占用时重试。
- 持久化结构变更属于兼容性变更，需说明旧版本能否读新数据、降级是否安全。

## 鉴权规则

- 三种模式由 `DAGU_AUTH_MODE` 决定：`none`、`basic`、`builtin`（默认）。
- `builtin` 使用 JWT，支持用户管理、API Key、按 DAG 的 Webhook 令牌与可选 OIDC/SSO。
- 五种角色：`admin`、`manager`、`developer`、`operator`、`viewer`，权限逐级收窄；新增端点必须显式声明所需角色。
- 密钥可来自环境变量、文件、Kubernetes Secret 或 Vault；每个密钥变量都有对应的 `_FILE` 形式，启动时读取，读取失败即终止启动。
- 协调器与 Worker 跨主机通信必须启用对等 TLS（`peer.insecure=false`），不得默认降级为 h2c。
- 日志、API 响应与错误信息中不得出现密钥、令牌或参数明文。

## 版本与生成代码

- 根目录 `VERSION` 是唯一版本号来源，Makefile 与前端构建均从它读取，不在 `.env` 或其他文件中重复硬编码。
- 生成代码不得手改：改 `api/v1/api.yaml` 后跑 `make api`，改 `proto/**/*.proto` 后跑 `make proto`，前端再跑 `pnpm gen:api`。

## 上游同步

本仓库是 Dagu 的低侵入式二次开发。`specs/`、`rfcs/`、`skills/` 保持英文与原有结构；中文文档只放在 `docs/zh-CN/`，不改写上游文件路径，以降低同步冲突。
