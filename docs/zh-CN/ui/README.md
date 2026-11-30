# UI

## 前置条件

- Go（最新稳定版）
- Node.js（最新稳定版）
- pnpm

## 开发说明

### 1. 启动后端服务

Dagu UI 依赖后端服务提供必要的数据，以便 UI 正常工作。在仓库根目录运行：

```bash
make run-server
```

该命令默认会在 127.0.0.1:8080 启动后端服务。如需使用其他地址或端口，可以修改后端配置文件中相应的设置。

### 2. 启动 Webpack 开发服务器

后端服务启动并运行后，你可以启动 Webpack 开发服务器来提供前端资源。为此，进入 ui/ 目录并执行以下命令：

```bash
cd ui/
pnpm install
pnpm dev
```

该命令将在 `127.0.0.1:8081` 启动 Webpack 开发服务器。打开浏览器并访问 http://localhost:8081 即可使用 UI。

### 3. 构建 bundle.js 文件

如果你需要构建 `bundle.js` 文件，其中包含所有必需的前端资源，可以使用以下命令：

```
cd ../
make ui
```

该命令会构建 `bundle.js` 文件并将其复制到 `internal/service/frontend/assets/`。Go 后端需要该文件才能把 JavaScript 打包进二进制。
