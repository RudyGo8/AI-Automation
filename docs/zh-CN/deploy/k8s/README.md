# Dagu Kubernetes 本地部署

本目录包含在本地机器上以分布式模式运行 Dagu 的 Kubernetes 清单，用于测试目的。

## 架构

该部署以**分布式执行模式**运行 Dagu：

- **1 个服务端 Pod**（`start-all`）：运行 Web UI、调度器和协调器（gRPC）
- **2 个 Worker Pod**：轮询协调器并执行 DAG 运行

**注意**：仅当 `DAGU_COORDINATOR_HOST` 设置为非 localhost 地址（不是 `127.0.0.1` 或 `localhost`）时，`start-all` 才会启动协调器。本部署显式将其配置为 `0.0.0.0`，以启用分布式执行。

## 前置条件

选择一种本地 Kubernetes 方案：

### 方案 1：Docker Desktop（最简单）
```bash
# Enable Kubernetes in Docker Desktop
# Settings → Kubernetes → Enable Kubernetes
```

### 方案 2：minikube
```bash
brew install minikube
minikube start
```

### 方案 3：kind（Kubernetes in Docker）
```bash
brew install kind
kind create cluster --name dagu-test
```

### 方案 4：k3d（最快）
```bash
brew install k3d
k3d cluster create dagu-test --agents 2
```

## 部署说明

### 1. 部署到 Kubernetes

这些清单默认使用官方 `ghcr.io/dagucloud/dagu:latest` 镜像，因此可以直接部署：

```bash
# Apply all manifests
kubectl apply -f deploy/k8s/

# Or apply individually in order:
kubectl apply -f deploy/k8s/namespace.yaml
kubectl apply -f deploy/k8s/configmap.yaml
kubectl apply -f deploy/k8s/pvc.yaml
kubectl apply -f deploy/k8s/server-deployment.yaml
kubectl apply -f deploy/k8s/worker-deployment.yaml
```

**可选：使用本地开发镜像**

如果你正在开发 Dagu 并希望测试本地改动：

```bash
# Build local image
docker build -t dagu:local .

# Load into cluster (for kind/k3d)
kind load docker-image dagu:local --name dagu-test
# OR
k3d image import dagu:local --cluster dagu-test

# Update deployments to use local image
sed -i '' 's|ghcr.io/dagucloud/dagu:latest|dagu:local|g' deploy/k8s/*-deployment.yaml
sed -i '' 's|imagePullPolicy: Always|imagePullPolicy: IfNotPresent|g' deploy/k8s/*-deployment.yaml
```

### 2. 验证部署

```bash
# Check all pods are running
kubectl get pods -n dagu-dev

# Expected output:
# NAME                           READY   STATUS    RESTARTS   AGE
# dagu-server-xxxxxxxxxx-xxxxx   1/1     Running   0          1m
# dagu-worker-xxxxxxxxxx-xxxxx   1/1     Running   0          1m
# dagu-worker-xxxxxxxxxx-xxxxx   1/1     Running   0          1m

# Check logs
kubectl logs -n dagu-dev -l component=server
kubectl logs -n dagu-dev -l component=worker
```

### 3. 访问 Web UI

服务端通过 NodePort 30080 暴露：

```bash
# For Docker Desktop / minikube
open http://localhost:30080

# For minikube specifically
minikube service dagu-server -n dagu-dev

# For kind, you may need port-forwarding
kubectl port-forward -n dagu-dev service/dagu-server 8080:8080
# Then access http://localhost:8080
```

## 测试分布式执行

### 1. 将示例 DAG 复制到服务端 Pod

```bash
# Get the server pod name
SERVER_POD=$(kubectl get pod -n dagu-dev -l component=server -o jsonpath='{.items[0].metadata.name}')

# Copy example DAG
kubectl cp deploy/k8s/example-dag.yaml dagu-dev/$SERVER_POD:/var/lib/dagu/dags/test-distributed.yaml

# Or create directly
kubectl exec -n dagu-dev $SERVER_POD -- sh -c 'cat > /var/lib/dagu/dags/test-distributed.yaml' < deploy/k8s/example-dag.yaml
```

### 2. 通过 Web UI 触发 DAG 执行

1. 打开 http://localhost:30080
2. 进入 DAGs
3. 找到「test-distributed」
4. 点击「Run」

### 3. 监控执行

```bash
# Watch worker logs to see which worker picks up the job
kubectl logs -n dagu-dev -l component=worker -f

# Check server logs
kubectl logs -n dagu-dev -l component=server -f

# View pod status
kubectl get pods -n dagu-dev -w
```

### 4. 验证分布式执行

示例 DAG 在每个步骤中输出主机名。检查日志以确认不同的 Worker 执行了该 DAG：

```bash
# Get execution logs from the UI or via CLI
kubectl exec -n dagu-dev $SERVER_POD -- dagu status test-distributed
```

## 配置

### Worker 扩缩容

```bash
# Scale to 5 workers
kubectl scale deployment dagu-worker -n dagu-dev --replicas=5

# Verify
kubectl get pods -n dagu-dev -l component=worker
```

### Worker 标签

Worker 配置有标签，用于基于能力的任务匹配。编辑 `worker-deployment.yaml` 进行自定义：

```yaml
args:
  - dagu
  - worker
  - --worker.labels
  - environment=dev,region=local,cluster=k8s,gpu=false
  - --worker.max-active-runs
  - "50"
```

DAG 可以在其 YAML 中指定所需的 Worker 标签：

```yaml
queue:
  enabled: true
  labels:
    - environment=dev
    - region=local
```

### 环境变量

修改 `configmap.yaml` 以调整配置：

- `DAGU_COORDINATOR_HOST`：协调器 gRPC 服务的绑定地址（分布式模式设为 `0.0.0.0`）
- `DAGU_COORDINATOR_ADVERTISE`：协调器向其他服务端组件通告的地址
- `DAGU_COORDINATOR_PORT`：协调器 gRPC 端口（默认：50055）
- Worker 部署传入 `--worker.coordinators=dagu-server:50055`，使 Worker 直接连接协调器服务
- `DAGU_PEER_INSECURE`：使用非加密 gRPC（本地环境设为 true）
- `DAGU_TZ`：时区

**重要**：分布式执行要正常工作，必须满足：
- `DAGU_COORDINATOR_HOST` 必须设为 `0.0.0.0`（不是 `127.0.0.1`）
- Worker 必须将 `--worker.coordinators` 或 `DAGU_WORKER_COORDINATORS` 设为协调器服务地址

修改后：
```bash
kubectl apply -f deploy/k8s/configmap.yaml
kubectl rollout restart deployment -n dagu-dev
```

### 使用指定版本

要固定使用特定版本而非 `latest`：

```bash
# Update both deployments
export DAGU_VERSION=2.11.1 # Image tags do not include a leading "v"
kubectl set image deployment/dagu-server -n dagu-dev dagu=ghcr.io/dagucloud/dagu:${DAGU_VERSION}
kubectl set image deployment/dagu-worker -n dagu-dev dagu=ghcr.io/dagucloud/dagu:${DAGU_VERSION}
```

## 故障排查

### Pod 无法启动

```bash
# Check pod events
kubectl describe pod -n dagu-dev -l app=dagu

# Check if pods are pulling image
kubectl get pods -n dagu-dev -w

# If using local image, ensure it's loaded into cluster
kind load docker-image dagu:local --name dagu-test
# OR
k3d image import dagu:local --cluster dagu-test
```

### Worker 无法连接

```bash
# Check worker logs for connection errors
kubectl logs -n dagu-dev -l component=worker

# Verify service DNS resolution
kubectl exec -n dagu-dev $SERVER_POD -- nslookup dagu-server

# Check coordinator is listening
kubectl exec -n dagu-dev $SERVER_POD -- netstat -tlnp | grep 50055
```

### PVC 无法绑定

```bash
# Check PVC status
kubectl get pvc -n dagu-dev

# Check available storage classes
kubectl get storageclass

# For minikube, enable default storage provisioner
minikube addons enable default-storageclass
minikube addons enable storage-provisioner
```

### 无法访问 Web UI

```bash
# For Docker Desktop
curl http://localhost:30080/health

# Port forward as fallback
kubectl port-forward -n dagu-dev service/dagu-server 8080:8080

# Check service
kubectl get svc -n dagu-dev
```

## 清理

```bash
# Delete all resources
kubectl delete -f deploy/k8s/

# Or delete namespace (removes everything)
kubectl delete namespace dagu-dev

# For kind/k3d, delete the entire cluster
kind delete cluster --name dagu-test
# OR
k3d cluster delete dagu-test
```

## 进阶：配合 TLS 使用

使用 TLS 进行类生产测试：

1. 生成证书（参见 Dagu 文档）
2. 创建 TLS Secret：
   ```bash
   kubectl create secret tls dagu-tls -n dagu-dev \
     --cert=path/to/cert.pem \
     --key=path/to/key.pem
   ```
3. 更新 configmap：
   ```yaml
   DAGU_PEER_INSECURE: "false"
   DAGU_PEER_CERT_FILE: "/etc/tls/tls.crt"
   DAGU_PEER_KEY_FILE: "/etc/tls/tls.key"
   ```
4. 在 Deployment 中挂载 Secret

## 后续步骤

- 增加更多 Worker 副本以进行负载测试
- 配置 Worker 标签以实现选择性执行
- 为生产环境设置持久化存储
- 启用 OpenTelemetry 链路追踪（可参考 `deploy/docker/compose.prod.yaml`）
- 配置 Prometheus 指标采集
