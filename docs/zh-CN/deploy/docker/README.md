# Docker 资产

本目录存放 Dagu 面向 Docker 的部署资产。

- `compose.minimal.yaml` – 轻量栈，包含 Web UI、调度器和协调器，用于本地实验。
- `compose.prod.yaml` – 类生产栈，包含 OpenTelemetry Collector 和 Prometheus。
- `otel-collector.yaml` – `compose.prod.yaml` 使用的默认 Collector 配置。
- `prometheus.yaml` – 与类生产 Compose 栈配套的抓取配置。
- `browser/` – 浏览器步骤的 Compose 配置：`compose.yaml` 使用 `seccomp-chromium.json` 运行开发镜像，该文件由 Docker 默认 seccomp 配置加上 Chromium 沙箱所需的用户命名空间调用构成。

在仓库根目录运行示例：

```bash
docker build -f Dockerfile.dev -t dagu:dev .
docker build -f Dockerfile.alpine -t dagu:alpine .
docker compose -f deploy/docker/compose.minimal.yaml up -d
```

标准 Ubuntu 镜像包含 CA 证书以及常见运行时工具，例如 `curl`、`git`、`jq`、OpenSSH 客户端和 `unzip`。Alpine 镜像保持精简，而开发镜像包含更完整的构建与语言工具链。

仅开发镜像在 amd64 和 arm64 上包含用于浏览器步骤的 Chromium；arm/v7 开发镜像不含浏览器。Chromium 保留其沙箱，而 Docker 默认 seccomp 配置会阻止该沙箱。在 `deploy/docker/browser/` 中运行 `docker compose up -d`：Compose 文件会应用 `seccomp-chromium.json` 和 1 GB 的 `/dev/shm`。镜像还会在 `/usr/share/dagu/seccomp-chromium.json` 处附带该配置，供 `docker run --security-opt seccomp=...` 使用。该配置作用于容器内的每个进程，而不仅是 Chromium：它允许 DAG 步骤在无参数过滤的情况下调用 `clone`、`setns` 和 `unshare`，因此仅当你信任该容器中的 DAG 步骤时才应使用。不要添加 `apparmor=unconfined`：在限制非特权用户命名空间的主机（例如 Ubuntu 24.04）上，它会阻止沙箱启动。当沙箱无法启动时，可用 `DAGU_BROWSER_SANDBOX=false` 将其关闭；仅对可信站点使用该设置。

Compose 栈以读写方式把 `deploy/docker/dags/` 挂载到服务端的 Dagu 服务上，以便 Dagu 写入首次运行的示例并保存 DAG 编辑。仅当使用不可变的 DAG 源时，才为该挂载添加 `:ro`。

生产环境的 Worker 有意不挂载 `dagu-data` 或 DAG 目录。它从协调器接收 DAG 定义、运行时 profile 和 Dagu 托管的密钥，然后通过 gRPC 返回状态、日志、产物和持久状态操作。其 TLS 凭据挂载不属于 Dagu 存储。只应额外添加工作流或直接密钥提供方所需的挂载、凭据和网络访问。

远程 CLI 上下文使用 Web/API 端点，而不是协调器端口。优先使用 HTTPS 端点并包含 API 路径，例如 `https://dagu.example.com/api/v1`。直接使用 `http://host:8080/api/v1` 形式的 URL 会在无传输加密的情况下发送 API 密钥；仅在可信或加密的网络上使用。

生产栈在启动前需要 `deploy/docker/tls/` 下存在以下由 CA 签发的 mTLS 文件：

```text
ca.crt
coordinator.crt
coordinator.key
client.crt
client.key
```

协调器证书必须覆盖 `dagu-coordinator` DNS 名称。文件缺失或无效会导致 Dagu 无法启动或连接。请确保私钥仅对容器用户可读。证书要求参见[传输安全指南](https://docs.dagu.sh/server-admin/distributed/transport-security)。

协调器端口 `50055` 保留在 `dagu-net` 内。在连接外部 Worker 之前，请将 `DAGU_COORDINATOR_ADVERTISE` 设置为协调器证书覆盖且这些 Worker 可访问的地址。仅向受限的 Worker 网络发布端口 `50055`。
