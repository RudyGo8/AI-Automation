# 发布 Dagu Helm Chart

本文档说明如何发布 `charts/dagu` 中的 Helm Chart。

## 一次性仓库设置

1. 在 `dagucloud/dagu` 中创建 `gh-pages` 分支。
2. 在 GitHub 仓库设置中，从 `gh-pages` 分支根目录启用 GitHub Pages。
3. 确保 GitHub Actions 可以使用 `GITHUB_TOKEN` 写入仓库内容。

本仓库中的发布工作流假定 `gh-pages` 分支已存在。这与上游 `helm/chart-releaser-action` 的前置条件一致。

## 触发 Chart 发布的条件

- 推送到 `main` 且修改了 `charts/dagu` 中打包 Chart 文件的提交会运行 `.github/workflows/chart-release.yaml`。
- 仅当 `charts/dagu/Chart.yaml` 中的 Chart `version` 尚未发布过时，才会创建新的 Chart 发布。
- Chart 发布的名称为 `helm-dagu-<chart-version>`。
- 工作流设置 `skip_existing: true`，因此当 GitHub 发布标签已存在时重新运行不会失败。
- 工作流设置 `mark_as_latest: false`，因此 Chart 发布不会取代仓库的应用发布成为 GitHub 的「最新发布」。
- 发布名称模板和固定的 Chart 发布正文定义在 `cr.yaml` 和 `charts/dagu/RELEASE.md` 中。

## 合并 Chart 发布之前

1. 更新 `charts/dagu/Chart.yaml -> version`。
   任何对打包 Chart 文件的修改，包括 `charts/dagu/README.md` 和 `charts/dagu/RELEASE.md`，都需要新的 Chart 版本。
2. 将 `Chart.yaml -> appVersion` 设为受支持的 Dagu 镜像版本。`values.yaml -> image.tag` 通常保持为空，以便继承 `appVersion`。
3. 确保 Chart 的 CI 工作流通过：
   - `helm lint --strict ./charts/dagu`
   - `helm template dagu ./charts/dagu`
   - `helm template dagu ./charts/dagu --set deploymentMode=distributed --set persistence.accessMode=ReadWriteMany --set persistence.storageClass=nfs-client`
   - `helm package ./charts/dagu`

`charts/dagu/RELEASING.md` 被 `.helmignore` 忽略，不属于打包的 Chart。`charts/dagu/RELEASE.md` 会被打包，并成为 Chart 发布的 GitHub 发布正文。

## 合并之后

1. 确认 `ReleaseHelmCharts` 工作流在 `main` 上执行成功。
2. 确认名为 `helm-dagu-<chart-version>` 的 GitHub Release 存在并包含 `.tgz` 包。
3. 确认 `gh-pages/index.yaml` 包含新的 Chart 版本。
4. 确认已发布的仓库可用：

```bash
helm repo add dagu https://dagucloud.github.io/dagu
helm repo update
helm search repo dagu
helm pull dagu/dagu --version <chart-version>
```

## 移除有问题的 Chart 版本

没有提供撤回已发布 Chart 版本的自动化流程。

若必须移除已发布的版本：

1. 删除 GitHub Release `helm-dagu-<chart-version>` 及其 Chart 资产。
2. 从 `gh-pages/index.yaml` 中移除该版本的条目。
3. 将 `index.yaml` 的修改提交到 `gh-pages`。
4. 发布新的 Chart 版本。不要复用已移除的版本号。
