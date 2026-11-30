# Dagu 架构

这是为贡献者准备的简短导览。从拥有该改动的包开始；在提交聚焦的 PR 之前，你不需要理解整个仓库。

```text
YAML / spec  ->  IR  ->  intake  ->  runtime  ->  executor
                                                   |
                                                   v
                                             files (persis)
                                                   |
                                                   v
                                             API / UI

internal/spec -> internal/ir -> internal/intake -> internal/runtime
                                      -> internal/runtime/builtin
                                      -> internal/persis
                                      -> internal/service/frontend -> ui/
```

## 入门包

- `internal/spec/` 解码用户编写的 YAML 并对其进行校验。
- `internal/ir/` 保存规范的 DAG 定义和持久化的运行状态。
- `internal/intake/` 接纳本地运行和排队运行。
- `internal/runtime/` 规划并运行工作流，包括重试和生命周期。
- `internal/persis/` 定义持久化契约与基于文件的适配器。
- `internal/service/frontend/` 提供 HTTP API、SSE、MCP 和内嵌的 UI 资产。
- `ui/` 是 React 与 TypeScript 前端。

执行器位于 `internal/runtime/builtin/` 下；其元数据、schema 和校验器通过 `internal/executor/registry/` 注册。

## 暂时无需关注

对于首次贡献，请先不要触碰分布式和可选子系统：`internal/service/coordinator/`、`internal/service/worker/`、`internal/llm/`、`internal/tunnel/`、`internal/license/`、`proto/` 以及 `internal/cmn/` 的大部分。

## 导入规则

`internal/persis/` 不得导入 `internal/service/*`，且 `internal/cmn/*` 保持与领域无关。完整规则集见 `AGENTS.md` 的「Architecture rules」一节。
