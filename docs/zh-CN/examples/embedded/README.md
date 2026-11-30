# 内嵌 Dagu 示例

这些示例展示另一个 Go 应用如何将 Dagu 作为库导入：

```go
import "github.com/dagucloud/dagu/v2"
```

内嵌 API 为实验性功能。它面向希望在本进程内运行 Dagu DAG，或将其分发到已有 Dagu 协调器，同时保持 Dagu 的 CLI 与服务端行为不变的应用程序。

## 本地执行

在当前进程中运行 DAG，状态由文件保存：

```sh
go run ./examples/embedded/local
```

该示例创建一个临时的 Dagu 主目录，加载 `examples/embedded/local/workflow.yaml`，传入参数，等待执行完成，并打印最终状态。

## 自定义执行器

注册进程内执行器并在 DAG YAML 中使用：

```sh
go run ./examples/embedded/custom-executor
```

当内嵌应用已有特定领域的 Go 代码，并希望 DAG 步骤直接调用这些代码而无需启动 shell 时，这种方式很有用。

## 分布式 Worker 执行

针对已有的 Dagu 协调器运行：

```sh
DAGU_COORDINATORS=127.0.0.1:50055 go run ./examples/embedded/distributed
```

该示例启动一个内嵌 Worker，并通过协调器分发 DAG。使用多个协调器时，请将 `DAGU_COORDINATORS` 设为以逗号分隔的列表。示例为本地开发选择了明文协调器传输；生产环境的内嵌方应改为提供 TLS 文件。
