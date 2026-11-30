# @dagucloud/dagu

> 一个强大的工作流编排引擎，提供简洁的声明式 YAML API

[![npm version](https://img.shields.io/npm/v/%40dagucloud%2Fdagu.svg)](https://www.npmjs.com/package/@dagucloud/dagu)
[![License: GPL v3](https://img.shields.io/badge/License-GPLv3-blue.svg)](https://www.gnu.org/licenses/gpl-3.0)

## 安装

```bash
npm install -g --ignore-scripts=false @dagucloud/dagu
```

`--ignore-scripts=false` 确保 npm 运行用于下载 Dagu 二进制的 postinstall 脚本。

或添加到你的项目：

```bash
npm install --ignore-scripts=false @dagucloud/dagu
```

## 用法

### 命令行

安装后即可使用 `dagu` 命令：

```bash
# Start the web UI and scheduler
dagu start-all

# Run a workflow
dagu start my-workflow.yaml

# Check workflow status
dagu status my-workflow.yaml
```

### 编程方式使用

```javascript
const { execute, getDaguPath } = require('@dagucloud/dagu');

// Get path to the binary
const daguPath = getDaguPath();

// Execute dagu commands
const child = execute(['start', 'workflow.yaml']);

// Or use async/await
const { executeAsync } = require('@dagucloud/dagu');

async function runWorkflow() {
  const result = await executeAsync(['start', 'workflow.yaml']);
  console.log('Exit code:', result.code);
  console.log('Output:', result.stdout);
}
```

## 支持的平台

本包为以下平台提供预编译二进制：

- **Linux**：x64、arm64、arm（v6/v7）、ia32、ppc64le、s390x
- **macOS**：x64（Intel）、arm64（Apple Silicon）  
- **Windows**：x64、ia32、arm64
- **FreeBSD**：x64、arm64
- **OpenBSD**：x64、arm64

如果你的平台不受支持，请从源码构建：https://github.com/dagucloud/dagu#building-from-source

## 特性

- **零依赖** - 单二进制，无运行时要求
- **声明式 YAML** - 以简洁的 YAML 格式定义工作流
- **Web UI** - 用于监控和管理的精美仪表盘
- **强大的调度** - Cron 表达式、依赖关系和复杂工作流
- **语言无关** - 运行任意命令、脚本或可执行文件

## 文档

详细文档请访问：https://github.com/dagucloud/dagu

## 许可证

GNU General Public License v3.0
