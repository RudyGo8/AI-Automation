# Dagu Helm Chart

用于在 Kubernetes 上部署 Dagu 的 Helm Chart。

## 前置条件

- Kubernetes 1.19+
- Helm 3.0+
- 默认 StorageClass 或已有的 PersistentVolumeClaim

默认的独立部署使用普通的 `ReadWriteOnce` 存储。可选的分布式部署需要 `ReadWriteMany` StorageClass，例如 NFS、EFS、CephFS 或 Azure Files。

## 安装

官方 Helm 仓库地址：

```text
https://dagucloud.github.io/dagu
```

添加仓库并安装 Chart：

```bash
helm repo add dagu https://dagucloud.github.io/dagu
helm repo update
helm upgrade --install dagu dagu/dagu \
  --namespace dagu \
  --create-namespace \
  --wait
```

默认安装在同一个 Pod 中运行 Dagu 的 Web UI、调度器和工作流执行器。Kubernetes 通过集群的默认 StorageClass 创建 `ReadWriteOnce` PVC。

打开 UI：

```bash
kubectl --namespace dagu port-forward service/dagu-ui 8080:8080
```

然后访问 <http://localhost:8080>。

Pod 就绪后，验证集群内连通性：

```bash
helm test dagu --namespace dagu
```

仅渲染清单而不安装：

```bash
helm template dagu dagu/dagu --namespace dagu
```

在源码检出目录中，本地 Chart 路径仍然可用：

```bash
helm upgrade --install dagu ./charts/dagu \
  --namespace dagu \
  --create-namespace \
  --wait
```

## 版本

`charts/dagu/Chart.yaml` 定义 Chart 的 `version`，也就是发布到 Helm 仓库的版本。

Chart 将默认 Dagu 镜像固定为 `Chart.appVersion`。留空 `image.tag` 即可使用该版本；测试其他应用发布版本时可以显式设置。默认拉取策略为 `IfNotPresent`。

关于 Chart 发布与仓库维护，请参阅 [`RELEASING.md`](https://github.com/dagucloud/dagu/blob/main/charts/dagu/RELEASING.md)。

## 部署模式

### 独立模式（默认）

独立模式在一个 Deployment 中运行 `dagu start-all`。该 Pod 提供 UI、API、调度器、队列和本地工作流执行能力。它使用常规的 `ReadWriteOnce` PVC 和 `Recreate` 部署策略，因此升级时不会争用同一个卷。

默认的每次运行工作根目录 `/data/dag-run-work` 使用该 PVC，无需额外的卷。若备份按 `/data` 下的单个子目录选择，则必须同时包含 `dag-runs` 和 `dag-run-work`。

对于评估 Dagu 以及不需要独立 Worker 池的中小型部署，这是推荐模式。

### 分布式模式

分布式模式创建独立的 UI、调度器、协调器和 Worker 池 Deployment。服务端组件共享一个 `ReadWriteMany` PVC；Worker 使用本地临时存储，并与协调器 Service 通信。

```yaml
deploymentMode: distributed

persistence:
  accessMode: ReadWriteMany
  storageClass: "<your-rwx-storage-class>"
```

协调器默认一个副本。设置为两个副本可以在某个 Pod 被替换时保持协调器端点可用：

```yaml
coordinator:
  replicas: 2
```

协调器副本必须共享同一个 `ReadWriteMany` 卷。该卷上的持久租约会为归属于所有者的 Worker 流量授权，因此即使另一个副本的进程 ID 或网络端点与原所有者不同，它也能继续执行活跃的运行。无需设置集群 ID：共享数据根目录就是所有权边界。Chart 会自动配置共享卷和稳定的协调器 Service。

升级时逐个替换协调器，不会创建激增副本。有两个或更多副本时，整个滚动过程中至少有一个协调器保持可用；只有一个副本时，替换会导致协调器短暂中断。首次从按进程 ID 隔离流量的版本升级时，较旧的 Pod 可能暂时拒绝处理已由较新 Pod 接受的工作流量。在该混合版本窗口期内，Worker 会通过可用副本重试最终状态、日志和产物的投递。

调度器同样默认一个副本。设置为两个副本可保持一个备用副本待命：

```yaml
scheduler:
  replicas: 2
```

调度器副本共享同一个 `ReadWriteMany` 卷并竞争同一把锁。持有锁的副本负责调度运行并消费队列。其他副本处于等待状态，当锁被释放或不再续期时，其中一个会接管。

镜像标签 `2.26.0` 及更早版本存在一个已知限制：若调度器停滞超过 `scheduler.lock_stale_threshold`，它可能在备用副本接管后再派发一次，导致同一个调度时隙执行两次。后续版本会在锁被接管之前停止派发。

Worker 池使用其已有的临时 `/data` 卷存放每次运行的工作文件，因此独立的工作根目录不需要额外的卷。若自定义部署在执行进程之间共享一个持久工作根目录，则必须在从嵌套工作目录布局升级之前排空这些进程。在过渡期间，旧版本和新版本不得并发执行同一次运行。

使用这些 values 安装：

```bash
helm upgrade --install dagu dagu/dagu \
  --namespace dagu \
  --create-namespace \
  --values distributed-values.yaml \
  --wait
```

### 对等 TLS

在分布式模式下，2.27.0 之后的 Dagu 版本中，协调器在 50055 端口同时提供 TLS 和明文 gRPC，而与其共享数据卷的调度器和 UI 无需任何设置即通过 TLS 连接。较早的镜像仍像以前一样不使用 TLS 连接，并忽略 `peer.existingCASecret`。无法承载 TLS 的网络路径，例如期望明文 gRPC 的 sidecar 代理，会回退到明文并继续正常工作。Chart 本身不生成 CA，因此每次运行 `helm template` 都会渲染出相同的输出。

Worker Pod 不共享该数据卷，因此在设置 `peer.existingCASecret` 之前它们不使用 TLS 连接。若要将其迁移到 TLS，请将 CA 存入包含 `ca.crt` 和 `ca.key` 键的 Secret，并在 `peer.existingCASecret` 中指定其名称：

```bash
dagu peer init --out ./dagu-peer
kubectl --namespace dagu create secret generic dagu-peer-ca \
  --from-file=ca.crt=./dagu-peer/ca.crt \
  --from-file=ca.key=./dagu-peer/ca.key
```

```yaml
peer:
  existingCASecret: dagu-peer-ca
```

请保持 `podSecurityContext.fsGroup` 为 Dagu 用户的组，以便 Pod 能读取该 Secret。在协调器以该 Secret 中的 CA 重启之前，已经开始使用它的 Pod 对协调器的调用会失败。若通过 `extraEnv` 设置 `DAGU_PEER_CERT_FILE` 使用自有证书，请将该值留空；同时设置两者时 Chart 会拒绝渲染。

集群外的 Worker 需要访问协调器的端口。请将 `coordinator.service.type` 设为 `LoadBalancer` 或 `NodePort`；UI 的 Ingress 不承载这部分流量。`coordinator.service.annotations` 可接受与提供商相关的设置，例如内部负载均衡器的设置。客户端校验固定的证书名称，因此负载均衡器只需透传 TCP，无需配置证书。

```yaml
coordinator:
  service:
    type: LoadBalancer
    annotations: {}
```

在 2.27.0 之后的 Dagu 版本中，将端口暴露到集群外之前，请通过 `extraEnv` 以 `DAGU_COORDINATOR_REQUIRE_TOKEN` 设置 Dagu 的 `coordinator.require_token: true`，使协调器只接受携带对等令牌的调用。同时设置 `peer.existingCASecret`，让集群内的 Worker Pod 通过 TLS 发送该令牌。若要让所有 Pod 都使用 TLS 且不回退到明文，还需在 `extraEnv` 中将 `DAGU_PEER_INSECURE` 设为 `false`；此时无法承载 TLS 的网络路径会直接失败。从你自己的 Secret 为每个 Pod 设置 `DAGU_PEER_TOKEN` 令牌，例如由 `dagu peer init` 写出的 `token` 文件创建。`extraEnv` 作用于每个 Dagu Pod，因此协调器、调度器、UI 和 Worker 使用同一个令牌：

```bash
kubectl --namespace dagu create secret generic dagu-peer-token \
  --from-file=token=./dagu-peer/token
```

```yaml
extraEnv:
  - name: DAGU_COORDINATOR_REQUIRE_TOKEN
    value: "true"
  - name: DAGU_PEER_TOKEN
    valueFrom:
      secretKeyRef:
        name: dagu-peer-token
        key: token
```

集群外的 Worker 在 `peer.token` 中设置相同的值。同时为其提供 `peer.existingCASecret` Secret 中的 `ca.crt`，并将 `peer.ca_cert_file` 指向该文件、设置 `peer.insecure: false`，使其使用 TLS 且从不回退到明文：

```yaml
peer:
  token: "<the token>"
  ca_cert_file: /etc/dagu/ca.crt
  insecure: false
```

### 优雅关闭

停止 Pod 会终止其中的 DAG 运行，而升级会停止每个 Pod。设置 `shutdown.drainTimeoutSeconds` 可让其先完成：正在停止的 Pod 之后不再启动新的运行，并在该时长内等待其运行中的运行结束。到最后仍在进行的运行会像以前一样被停止。每个 Pod 的 `terminationGracePeriodSeconds` 会变为排空时长加上清理所需的余量。

```yaml
shutdown:
  drainTimeoutSeconds: 300
```

在独立模式下，升级会等待排空完成，因为只有一个 Pod 能使用数据卷，因此请为 `helm upgrade --wait` 指定比排空时长加上新 Pod 就绪所需时间更长的 `--timeout`，例如 300 秒排空可设置为 `--timeout 10m`。Worker Pod 的宽限期为排空时长加上 `worker.shutdownTimeoutSeconds`（Dagu 默认值为 60）再加 15 秒；请设置该值而不是 `extraEnv` 中的 `DAGU_WORKER_SHUTDOWN_TIMEOUT`，以保证两者一致。在分布式模式下，服务端和调度器 Pod 只承载仍留在本地执行的运行，每个 Worker Pod 各自排空自己的运行。默认值 `0` 会立即停止运行，并将宽限期保留为 Kubernetes 默认值。镜像标签 `2.26.0` 及更早版本不会排空。

## 配置

将 `nameOverride` 和 `fullnameOverride` 留空即可使用由发布名称派生的资源名。只有在集群命名规范要求不同前缀时才设置它们。

### 持久化

当 `persistence.storageClass` 为空时，Chart 使用集群的默认 StorageClass 创建 PVC。若集群没有合适的默认 StorageClass，请显式设置：

```yaml
persistence:
  storageClass: standard
  size: 20Gi
```

默认情况下，卸载 Helm 发布时会保留 PVC。若希望 Helm 随发布一并删除，请设置 `persistence.retain: false`。

若要复用由该发布之外管理的 PVC，请设置其名称。Chart 会挂载它，但不会创建或删除它：

```yaml
persistence:
  existingClaim: dagu-data
```

`persistence.enabled` 必须保持为 `true`。分布式模式要求 `persistence.accessMode: ReadWriteMany`，使用已有 claim 时也是如此；独立模式接受任何一种受支持的访问模式。声明的访问模式必须与已有 PVC 一致。Helm 无法在渲染 Chart 时检查该 PVC。

Chart 默认设置 `podSecurityContext.fsGroup: 1000`，以便镜像入口点切换到默认 Dagu 用户后 `/data` 仍可写入。自定义 `PUID` 或 `PGID` 时，请让 `fsGroup` 与之匹配。

### 服务账号

Chart 会创建一个发布范围内的 Kubernetes ServiceAccount，并将其分配给每个 Dagu Pod。当 Dagu 应使用工作负载身份时，请添加与提供商相关的注解：

```yaml
serviceAccount:
  create: true
  name: ""
  annotations:
    example.com/workload-identity: dagu
```

若要使用在发布之外管理的账号，请设置其名称而不创建它：

```yaml
serviceAccount:
  create: false
  name: dagu-runtime
```

当 `create: false` 与空名称同时使用时，Pod 使用命名空间的 `default` ServiceAccount。Chart 不授予 Kubernetes API 权限。请单独将所需的 Role 或 ClusterRole 绑定到所选账号，包括 Dagu 的 Kubernetes Secret 提供程序所使用的访问权限。

### 附加卷

`extraVolumes` 和 `extraVolumeMounts` 为每个 Dagu 容器添加基于文件的配置。例如，挂载自定义 CA 包并使其可供工作流进程使用：

```yaml
extraVolumes:
  - name: ca-bundle
    secret:
      secretName: dagu-ca-bundle

extraVolumeMounts:
  - name: ca-bundle
    mountPath: /etc/ssl/certs/dagu-ca-bundle.pem
    subPath: ca-bundle.pem
    readOnly: true

extraEnv:
  - name: SSL_CERT_FILE
    value: /etc/ssl/certs/dagu-ca-bundle.pem

config:
  envPassthrough:
    - SSL_CERT_FILE
```

附加卷的名称不得与 Chart 管理的 `data` 和 `config` 卷冲突。所引用的 Secret、ConfigMap、PVC 或 CSI 资源在适用时必须存在于该发布的命名空间中。

### Worker 池

Worker 池仅在分布式模式下使用。每个池创建一个 Kubernetes Deployment，具有独立的副本数、标签、资源和调度约束。DAG 通过 `workerSelector` 标签选择 Worker，该标签需与池的标签匹配。

```yaml
workerPools:
  general:
    replicas: 2
    labels: {}
    dataVolume:
      sizeLimit: "2Gi"
    resources:
      requests:
        memory: "128Mi"
        cpu: "100m"
        ephemeral-storage: "1Gi"
      limits:
        memory: "256Mi"
        cpu: "200m"
        ephemeral-storage: "2Gi"
    nodeSelector: {}
    tolerations: []
    affinity: {}

  gpu:
    replicas: 1
    labels:
      gpu: "true"
    resources:
      requests:
        memory: "512Mi"
        cpu: "500m"
        nvidia.com/gpu: "1"
      limits:
        memory: "1Gi"
        cpu: "1000m"
        nvidia.com/gpu: "1"
    nodeSelector:
      nvidia.com/gpu.present: "true"
    tolerations:
      - key: nvidia.com/gpu
        operator: Exists
        effect: NoSchedule
    affinity: {}
```

`labels: {}` 的池（如上面的 `general`）会匹配任何没有 `workerSelector` 的 DAG。要将 DAG 路由到特定池，请在 DAG 定义中设置与池标签匹配的 `workerSelector`：

```yaml
# In your DAG file
workerSelector:
  gpu: "true"
```

每个 Worker Pod 以 `<pod name>@<pid>` 作为其 Worker ID 上报。Deployment 在每次滚动时用新名称替换其 Pod，因此这些 Worker 不是节点，也不会留下离线节点。若要在滚动过程中保持某个池的 Worker ID 不变，请为该池设置稳定的 `workerId`；2.27.0 之后的 Dagu 版本会在 `dagu nodes list` 和 Nodes 页面中将此类 Worker 作为 Worker 节点列出并显示其标签。一个 ID 对应一个 Worker，因此 Chart 会拒绝为多副本的池设置 `workerId`，也会拒绝两个池使用相同的 ID：

```yaml
workerPools:
  gpu:
    replicas: 1
    workerId: gpu-01
    labels:
      gpu: "true"
```

此类池使用 `Recreate` 策略，因此滚动时会先停止旧 Pod 再启动新 Pod。手动删除的 Pod 会被立即替换，因此在其终止宽限期内可能有两个 Pod 上报相同的 ID。

2.0.9 之前的 Chart 版本将 Worker ID 设置为 Pod 名称。升级后，Worker ID 会从 `<pod>` 变为 `<pod>@<pid>`。

已有池的 Deployment 会保留 Kubernetes 填充的 `rollingUpdate` 设置，而 `Recreate` 策略禁止这些设置，因此为池添加 `workerId` 的升级会因 `spec.strategy.rollingUpdate: Forbidden` 失败。请在升级前通过一次请求切换池的策略。Deployment 的名称为 `<fullname>-worker-<pool>`，例如名为 `dagu` 的发布对应 `dagu-worker-gpu`：

```bash
kubectl patch deployment dagu-worker-gpu --namespace dagu --type=json \
  -p='[{"op":"replace","path":"/spec/strategy/type","value":"Recreate"},{"op":"remove","path":"/spec/strategy/rollingUpdate"}]'
```

### 跨源浏览器访问

跨源浏览器访问默认禁用。这不影响内置的 Dagu UI，因为它与 API 同源。若要允许独立的浏览器应用调用 Dagu，请列出其确切的源：

```yaml
config:
  corsAllowedOrigins:
    - https://app.example.com
    - https://admin.example.com
```

仅当允许任何网站调用 API 时才设置 `config.corsAllowedOrigins: ["*"]`。通配符 CORS 不允许携带凭据，在 `auth.mode: none` 时风险尤其高。

### 允许的主机名

在不需要凭据的场景（`auth.mode: none` 的所有请求，以及首次管理员设置），Dagu 可被以下名称访问：IP 地址、单标签名称、特殊用途域 `localhost`、`local`（包括 `svc.cluster.local`）、`internal`、`test`、`example`、`invalid`、`alt`、`home.arpa` 和 `service.arpa` 下的名称、`config.publicUrl` 的主机，以及已列出的名称。它还会响应自身主机名（在 Kubernetes 中即 Pod 的单标签名称）和已连接的 Tailscale 隧道名称。这可阻止 DNS 重绑定页面，因为这类页面需要一个公共 DNS 能解析的名称。启用 Chart 的 Ingress 时，Chart 会加入 `ingress.host`。请列出访问 Dagu 时使用的其他名称：

```yaml
config:
  allowedHosts:
    - dagu.example.com
    - .corp.example.com # the domain and its subdomains
    - .lan # a private domain no standard reserves
```

`["*"]` 接受所有主机名并对这些请求关闭该检查，此时任何网站都可以通过 DNS 重绑定访问 `auth.mode: none` 的 Dagu，或访问全新安装的设置页面。仅在用户浏览器无法访问 Dagu 时才使用它。

### IP 访问允许列表

将每个 UI 和 API HTTP 路由限制到特定的客户端地址或网段：

```yaml
config:
  ipAccess:
    allowedIPs:
      - 203.0.113.10
      - 10.0.0.0/8
    trustedProxies:
      - 10.42.0.0/16
```

`allowedIPs` 接受 IPv4 和 IPv6 地址或 CIDR 网段。空列表会禁用过滤。当 Dagu 运行在 Ingress 或反向代理之后时，只在 `trustedProxies` 中列出代理网段；来自其他所有对端的转发头都会被忽略。代理必须移除客户端提供的转发头，并设置或追加经校验的客户端地址。

该允许列表覆盖健康检查和指标路由。启用后，Chart 使用 TCP 存活探针、就绪探针和连接检查，因此 Kubernetes 无需为节点或测试 Pod 地址添加 HTTP 允许列表豁免。

### 环境变量透传

Dagu 在将主机/容器环境变量暴露给工作流步骤之前会对其进行过滤。若要允许额外的运行时环境变量，例如代理或证书设置，请同时配置：

- `extraEnv`，将源环境变量放入 Dagu Pod
- `config.envPassthrough` 或 `config.envPassthroughPrefixes`，将选定的环境变量转发到步骤执行中

示例：

```yaml
config:
  envPassthrough:
    - SSL_CERT_FILE
  envPassthroughPrefixes:
    - HTTP_
    - HTTPS_
    - NO_

extraEnv:
  - name: HTTP_PROXY
    value: http://proxy.example.com:8080
  - name: HTTPS_PROXY
    value: http://proxy.example.com:8080
  - name: NO_PROXY
    value: 127.0.0.1,localhost,.svc
  - name: SSL_CERT_FILE
    value: /etc/ssl/certs/custom-ca.pem
```

`config.envPassthrough` 按确切的环境变量名匹配。`config.envPassthroughPrefixes` 按前缀匹配。已有的内置默认值，例如 Kubernetes 服务发现环境变量，仍会自动生效。

### 许可证

将 Dagu 许可证密钥存储在 Helm 发布所在命名空间的 Kubernetes Secret 中：

```bash
kubectl --namespace dagu create secret generic dagu-license \
  --from-literal=license-key='<your-license-key>'
```

在 Chart 中引用该 Secret：

```yaml
license:
  existingSecret: dagu-license
  secretKey: license-key
```

`license.secretKey` 默认为 `license-key`，因此安装时也可以只设置 Secret 名称：

```bash
helm upgrade --install dagu dagu/dagu \
  --namespace dagu \
  --set license.existingSecret=dagu-license
```

Chart 将所选 Secret 的值以 `DAGU_LICENSE_KEY` 暴露给服务器容器。分布式模式下独立的调度器、协调器和 Worker Pod 不会获得该值。

由 Secret 支撑的环境变量在 UI Pod 启动时读取。轮换许可证 Secret，或轮换下文所述的 OIDC 客户端 Secret 后，请重启 UI Deployment 以读取新值：

```bash
kubectl --namespace dagu rollout restart deployment \
  --selector app.kubernetes.io/instance=dagu,app.kubernetes.io/component=ui
```

该示例使用发布名称 `dagu`；若发布使用其他名称，请替换该 instance 标签值。该选择器同样适用于 `nameOverride` 和 `fullnameOverride`。

### 认证

默认情况下，Chart 使用内置认证。首次运行时，请访问 UI 通过设置页面创建管理员账号。

```yaml
auth:
  mode: "builtin"  # Options: "none", "basic", "builtin" (default)
  builtin:
    token:
      secret: ""               # optional: generated when empty
      ttl: "24h"
```

#### 基本认证

基本认证使用存储在已有 Secret 中的用户名和密码：

```bash
kubectl --namespace dagu create secret generic dagu-basic-auth \
  --from-literal=username=admin \
  --from-literal=password='<strong-password>'
```

```yaml
auth:
  mode: basic
  basic:
    existingSecret: dagu-basic-auth
    usernameKey: username
    passwordKey: password
```

凭据仅暴露给服务器容器，不会写入 Chart 管理的 ConfigMap。轮换 Secret 后请重启 UI Deployment，以便 Pod 读取新值。

#### 禁用认证

禁用认证：

```bash
helm upgrade --install dagu dagu/dagu \
  --namespace dagu \
  --set auth.mode=none
```

#### OIDC

OIDC 作为内置认证的一部分运行，需要有效的许可证。许可证可以来自 `license.existingSecret`、`extraEnv` 中受支持的许可证变量、离线许可证文件，或已持久化在共享卷上的激活数据。在测试 OIDC 登录之前，请先通过设置页面创建首个内置管理员。

将提供商的客户端密钥存储在发布的命名空间中：

```bash
kubectl --namespace dagu create secret generic dagu-oidc \
  --from-literal=client-secret='<your-oidc-client-secret>'
```

通过 Helm values 配置提供商和授权策略：

```yaml
auth:
  mode: builtin
  oidc:
    enabled: true
    clientId: dagu
    clientUrl: https://dagu.example.com
    issuer: https://idp.example.com
    scopes: [openid, profile, email]
    whitelist: []
    autoSignup: true
    allowedDomains:
      - example.com
    buttonLabel: Login with SSO
    clientSecret:
      existingSecret: dagu-oidc
      secretKey: client-secret
    roleMapping:
      defaultRole: viewer
      groupsClaim: groups
      groupMappings:
        dagu-org-admins: admin
      workspaceMappings:
        payments-team:
          - workspace: payments
            role: developer
        sre-team:
          - workspace: infra
            role: operator
      defaultWorkspaceAccess: none
      roleAttributePath: ""
      roleAttributeStrict: false
      skipOrgRoleSync: false
```

Chart 将提供商设置、访问过滤器和完整的角色映射渲染到 ConfigMap 中的 `dagu.yaml`。只有客户端密钥保留在 Kubernetes Secret 中，并以 `DAGU_AUTH_OIDC_CLIENT_SECRET` 暴露给服务器容器。

全局 `groupMappings` 优先于 `workspaceMappings`。工作区角色可以是 `manager`、`developer`、`operator` 或 `viewer`；`admin` 仅适用于全局映射。将 `defaultWorkspaceAccess` 设为 `none` 可拒绝未匹配用户访问具名工作区，设为 `all` 则对所有工作区应用 `defaultRole`。Chart 保留 Dagu 运行时兼容的默认值 `all`，即每个通过校验但未匹配的 OIDC 用户都对所有具名工作区拥有 viewer 访问权限；若默认需要隔离工作区，请显式设为 `none`。

#### 代理

代理认证适用于认证型反向代理是访问 UI 唯一网络路径的部署场景。它需要内置认证、`auth.proxy.enabled: true` 和一个 UI 副本。信任约定、oauth2-proxy 与 ingress-nginx 配置、NetworkPolicy 示例、校验和恢复指南请参阅 [`PROXY_AUTH.md`](./PROXY_AUTH.md)。默认情况下，未匹配的代理用户仍可登录，但不会获得任何具名工作区的授权，同时保留对无标签 DAG 及其日志的全局 viewer 权限。设置 `auth.proxy.roleMapping.requireMapping: true` 可要求存在匹配的全局或工作区映射。除非启用 `auth.proxy.roleMapping.skipOrgRoleSync`，否则每次登录都会为已有代理用户重新计算权限。

### 组件资源

在独立模式下，`ui.resources` 控制合并的 Dagu Pod。调度器、协调器和 Worker 池的资源仅在分布式模式下生效。

默认的服务器 Pod 设置了资源请求但没有资源限制，因为本地执行的工作流进程共享其容器。当工作负载的规模边界已知时，请设置资源限制。

```yaml
image:
  repository: ghcr.io/dagucloud/dagu
  tag: "" # Uses Chart.appVersion
  pullPolicy: IfNotPresent

ui:
  replicas: 1
  resources:
    requests:
      memory: "256Mi"
      cpu: "250m"

coordinator:
  replicas: 1
  resources:
    requests:
      memory: "128Mi"
      cpu: "100m"

scheduler:
  replicas: 1
  resources:
    requests:
      memory: "256Mi"
      cpu: "250m"

workerPools:
  general:
    replicas: 2
    labels: {}
    dataVolume:
      sizeLimit: "2Gi"
    resources:
      requests:
        memory: "128Mi"
        cpu: "100m"
        ephemeral-storage: "1Gi"
      limits:
        memory: "256Mi"
        cpu: "200m"
        ephemeral-storage: "2Gi"
```

使用 `nodeSelector`、`tolerations`、`affinity` 和 `priorityClassName` 为所有 Dagu Pod 进行调度。Worker 池上非空的调度值会覆盖该池对应的全局值。`priorityClassName` 指定一个已有的 PriorityClass，Chart 不会创建它。`imagePullSecrets` 和 `podAnnotations` 同样会应用到每个 Dagu Pod。

`worker.maxActiveRuns` 控制每个分布式 Worker 进程处理的最大并发运行数。

强制使用其他标签：

```yaml
image:
  tag: "<dagu-version>"
```

## 访问 UI

对于常规的内部部署，请将这些设置保存为 `dagu-values.yaml`，并将内部 DNS 指向 Ingress 控制器：

```yaml
ingress:
  enabled: true
  className: your-ingress-class
  host: dagu.internal.example.com
  tls:
    enabled: true
    secretName: dagu-internal-tls

config:
  publicUrl: https://dagu.internal.example.com
```

应用这些 values：

```bash
helm upgrade --install dagu dagu/dagu \
  --namespace dagu \
  --create-namespace \
  --values dagu-values.yaml \
  --wait
```

将 `your-ingress-class` 替换为集群中已安装的控制器。内置 UI 和 API 使用相同的主机，因此该配置不需要 `config.corsAllowedOrigins`。若启用了 OIDC，请为 `auth.oidc.clientUrl` 使用相同的 URL，并向身份提供商注册其 `/oidc-callback` URL。

代理请求头认证无法使用 Chart 管理的 Ingress，因为 Chart 无法验证与提供商相关的外部认证行为。请保持 `ingress.enabled: false`，并按照 [`PROXY_AUTH.md`](./PROXY_AUTH.md) 创建不可绕过代理的认证 Ingress。

Ingress 默认禁用，因为 Chart 无法得知集群的 ingress class、DNS 名称或 TLS Secret。UI Service 保持为 `ClusterIP`。对于没有 Ingress 控制器的集群，请将 `ui.service.type` 设为 `LoadBalancer` 或 `NodePort`；`ui.service.annotations` 支持与提供商相关的内部负载均衡器设置。

`ui.service.port` 控制 Kubernetes Service 暴露的端口。Dagu 仍监听 `ui.containerPort`（默认 8080），因此 Service 可以暴露 80 端口而无需容器绑定特权端口：

```yaml
ui:
  containerPort: 8080
  service:
    port: 80
```

当 `ingress.tls.enabled` 为 true 时，将 `ingress.tls.secretName` 设为 TLS Secret；若 Ingress 控制器提供默认证书，则留空。

使用默认值进行临时访问：

```bash
kubectl --namespace dagu port-forward service/dagu-ui 8080:8080

# Visit http://localhost:8080
```

## 存储约束

两种部署模式下的状态都基于文件存储：

- 独立模式运行一个副本，默认使用 `ReadWriteOnce` PVC。
- 分布式模式要求 UI、调度器和协调器共享 `ReadWriteMany` 存储。
- Worker 使用 Pod 的临时存储存放本地运行时文件。
- Dagu 不需要外部数据库。

## 卸载

```bash
helm uninstall dagu --namespace dagu
```

默认会保留 `dagu-data` PersistentVolumeClaim 及其数据。当数据不再需要时，请显式删除：

```bash
kubectl delete pvc dagu-data --namespace dagu
```

通过 `persistence.existingClaim` 提供的已有 claim 从不会被 Chart 创建或删除。若使用其他发布名称或名称覆盖，可用 `kubectl get pvc --namespace <namespace> -l app.kubernetes.io/instance=<release>` 定位 Chart 创建的 PVC。
