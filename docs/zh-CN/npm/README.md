# Dagu 的 NPM 包

本目录包含用于通过 npm 分发 Dagu 二进制的 npm 包结构。

## 关于版本的重要说明

**所有 package.json 文件中的版本都是占位符！** 它们使用 `0.0.0-development` 作为版本号。

这些版本会在发布流程中自动更新：

1. 创建 GitHub 发布时（例如 v1.16.4）
2. GitHub Actions 工作流（`npm-publish.yaml`）运行
3. 它将所有包版本更新为与发布版本一致
4. 然后以正确的版本发布所有包

## 包结构

```
npm/
├── dagu/                # Main package (users install this)
├── dagu-linux-x64/      # Platform-specific packages
├── dagu-linux-arm64/    # (automatically installed as dependencies)
├── dagu-darwin-x64/
├── dagu-darwin-arm64/
└── ...
```

## 开发版本

`0.0.0-development` 版本表示：
- 这些包不应手动发布
- 版本由 CI/CD 流水线控制
- 本地测试使用这些占位版本

## 版本管理的工作方式

1. **源码控制**：所有 package.json 文件都带有 `0.0.0-development`
2. **发布触发**：打发布标签时（例如 `git tag v1.16.4`）
3. **CI 更新**：工作流将所有版本更新为 `1.16.4`
4. **NPM 发布**：包以发布版本发布
5. **用户安装**：用户获得版本正确的包

这确保了所有包之间的版本一致性，并避免以错误的版本意外发布。
