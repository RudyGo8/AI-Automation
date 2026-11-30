Dagu 的 Helm Chart 发布。

本 GitHub 发布将打包好的 `dagu` Helm Chart 发布到 `https://dagucloud.github.io/dagu` 上的 Helm 仓库。它不是 Dagu 应用二进制发布。

使用以下命令安装 Chart：

```bash
helm repo add dagu https://dagucloud.github.io/dagu
helm repo update
helm upgrade --install dagu dagu/dagu \
  --namespace dagu \
  --create-namespace \
  --wait
```

默认的独立模式使用 `ReadWriteOnce` 访问模式和集群的默认 StorageClass。分布式安装可以选择独立的 Worker 和 `ReadWriteMany` 存储。

应用发布使用单独的 `vX.Y.Z` 标签。
