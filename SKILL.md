# SKILL

本文件只记录可重复执行的实操命令。业务需求见 `prd.md`，架构边界见 `CLAUDE.md`。

## 锚点

- [#本地启动](#本地启动)
- [#按范围测试](#按范围测试)
- [#代码生成与校验](#代码生成与校验)
- [#打包发布](#打包发布)
- [#Schema 迁移](#schema-迁移)
- [#常见排查](#常见排查)

## 本地启动

首次运行会自动从 `.env.example` 生成本地 `.env`。

```sh
./run.sh            # feature 分支：后端 8080 + 前端 8081 热重载
./run.sh --docker   # 改用 compose.dev.yaml
./stop.sh           # 停止并清理 PID
./stop.sh --docker  # 停止容器
```

`main` 分支下 `./run.sh` / `./stop.sh` 管理 `compose.prod.yaml` 正式栈。

不用脚本时：

```sh
make run-server                 # 后端，8080
cd ui && pnpm install --frozen-lockfile && pnpm dev   # 前端，8081
make run                        # 仅构建并运行 CLI
make run-scheduler              # 仅调度器
```

版本号统一读根目录 `VERSION`：

```sh
make version                    # 打印当前构建版本
cat VERSION
```

## 按范围测试

先跑最窄的包，再逐步放大。

```sh
go test ./internal/spec/...                    # 单个包
make test TEST_TARGET=./internal/runtime/...   # 目录树（带 race）
make test                                      # 全量 Go 测试
make test-coverage                             # 覆盖率
make conformance                               # 行为规范黑盒测试
make test-e2e                                  # 浏览器端到端
```

前端：

```sh
cd ui && pnpm test          # vitest
cd ui && pnpm typecheck     # tsc --noEmit
cd ui && pnpm test:e2e      # playwright（首次需 pnpm test:e2e:install）
cd ui && pnpm build         # 生产构建校验
```

提交前的质量闸门：

```sh
make fmt      # go fix + go fmt + lint 自动修复
make check    # 格式与 lint 检查（含 Windows 交叉检查）
make lint     # golangci-lint
```

`git commit` 时 husky 会对暂存的前端文件跑 lint-staged，只处理本次改动，不做全仓格式化。

## 代码生成与校验

生成文件禁止手改，改源文件后重新生成。

```sh
make api            # api/v1/api.yaml → Go 服务端类型
make swagger        # 生成 swagger
make proto          # proto/**/*.proto → gRPC 代码
cd ui && pnpm gen:api   # OpenAPI → 前端类型
make ui             # 构建前端并复制内嵌资源
make llms           # skills/dagu → llms.txt
```

## 打包发布

```sh
make bin                              # .local/bin/dagu
make build                            # 前端 + 二进制
make build-image VERSION=$(make version)   # 构建镜像
```

发布走 `.goreleaser.yaml`，多架构交叉编译在 CI 完成。发版时同步更新根目录 `VERSION`，它是唯一版本来源。

注意：`make changelog` 会用 `changelog-from-release` 从 GitHub Releases 重新生成 `CHANGELOG.md`，会覆盖手工维护的内容。手工记录期间不要执行该目标。

## Schema 迁移

工作流 YAML 存在 v1 → v2 的破坏性变更，字段映射见 `docs/zh-CN/SCHEMA_MIGRATION.md`。

```sh
make api-validate     # 校验 OpenAPI 源文件
.local/bin/dagu validate <dag.yaml>   # 校验单个工作流
```

持久化结构变更时需同时验证：旧版本能否读取新数据、降级是否安全、协调器与 Worker 混版本是否可协作。

## 常见排查

```sh
.local/bin/dagu version            # 版本是否符合预期
.local/bin/dagu status <dag>       # 运行状态
.local/bin/dagu history <dag>      # 执行历史
.local/bin/dagu dry <dag>          # 试运行，只看计划
```

- 后端起不来：看 `.local/logs/backend.log`，确认 8080 未被占用。
- 前端 404 或接口跨域：确认 `ui/webpack.dev.js` 的代理指向 8080。
- 版本号异常：根目录 `VERSION` 是否被改动，`make version` 是否与之一致。
- 提交被 hook 拦截：`cd ui && pnpm exec lint-staged --relative` 单独复现。
- 分布式运行不派发：确认 `DAGU_COORDINATOR_HOST` 非 `127.0.0.1`，Worker 的 `DAGU_WORKER_COORDINATORS` 指向协调器，对等 TLS 配置一致。
- Windows 上文件操作报占用：必须走 `internal/cmn/fileutil`，不要直接用 `os.Rename`。
