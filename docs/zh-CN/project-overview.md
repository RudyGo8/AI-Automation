<div align="center">
  <p>
    <a href="../../README.md">项目入口</a> ·
    <strong>简体中文全文</strong> ·
    <a href="../../README.en.md">English</a> ·
    <a href="./README.md">中文文档索引</a>
  </p>
  <a href="https://dagu.sh">
    <img src="../../assets/images/hero-logo.png" width="720" alt="Dagu：为那些主业不是编排的团队而生">
  </a>
  <p>
    <a href="https://docs.dagu.sh">文档</a> ·
    <a href="https://docs.dagu.sh/getting-started/cli">CLI</a> ·
    <a href="https://petstore.swagger.io/?url=https://raw.githubusercontent.com/dagucloud/dagu/main/api/v1/api.yaml">API</a> ·
    <a href="https://docs.dagu.sh/writing-workflows/examples">示例</a> ·
    <a href="https://dagu-demo-f5e33d0e.dagu.sh">在线演示</a>
    <code>(用户名/密码：demouser)</code> ·
    <a href="https://discord.gg/gpahPUjGRk">Discord</a>
  </p>
</div>

<h1>Dagu</h1>

Dagu 是一个面向运维与内部自动化的本地优先工作流引擎。它开源且可自托管：单个二进制文件，内置 Web UI，无需外部数据库或消息中间件，可运行在 Linux、macOS 和 Windows 上。用声明式 YAML 格式定义 [DAG](https://en.wikipedia.org/wiki/Directed_acyclic_graph)，并通过 Dagu Action 原生支持 shell 命令、Docker 容器、Kubernetes Job、通过 SSH 执行远程命令等能力。

Dagu 把现有的脚本和运维手册变成生产级工作流，具备调度、重试、人工任务和运行历史。它运行在你的数据和凭据所在之处：本地部署、离线环境、边缘或云上，并可从单节点扩展到 Worker 集群。

**核心亮点：**

- 单二进制安装。
- 自包含：无需外部 DBMS 或消息中间件。
- 可运行于 Linux、macOS 和 Windows。
- 声明式 YAML 格式定义 DAG。
- 无需改造即可运行现有 shell 命令、Docker 容器、Kubernetes Job 和 SSH 远程命令。
- 可组合可复用的子 DAG，并通过并发控制并行执行。
- 使用 cron 语法、时区、重叠策略和补跑窗口调度工作流。
- 把日志、运行历史、重试、通知和 Webhook 触发器集中在一处。
- 内置 MCP Server，可查看工作流与运行、维护 Wiki 页面、应用变更并控制运行。
- 可选在 Dagu Console 中监控：一处查看每台服务端的运行与趋势，并在工作流失败或服务端停止上报时发送邮件。需主动开启，仅出站 HTTPS，仅上报元数据。

## 快速了解

想快速了解工作流如何定义，请参阅示例。

<div align="center">
  <a href="https://dagu.sh/dagu-film.mp4">
    <img src="../../assets/images/dagu-film-poster.jpg" width="720" alt="观看 Dagu 短片：你的代码是引擎，Dagu 是驾驶舱">
  </a>
</div>

| 运行详情 | 步骤日志 | Wiki |
|---|---|---|
| ![暗色模式下的运行详情](../../assets/images/readme-run-details-dark.png) | ![暗色模式下的工作流日志](../../assets/images/readme-logs-dark.png) | ![暗色模式下的工作流 Wiki](../../assets/images/readme-wiki-dark.png) |

**在线试用：** [在线演示](https://dagu-demo-f5e33d0e.dagu.sh)（凭据：`demouser` / `demouser`）

## 为什么选择 Dagu？

编排不是你的主业。你有一些已经能正常工作的脚本和容器，只是想要定时调度、重试、依赖关系，以及一个查看日志的地方。常见选择各有代价：

- **cron** 能运行命令，但不提供依赖、重试和历史记录。
- **Airflow** 能做编排，但你需要为它运维一整套平台（调度器、元数据数据库、Worker、Python 环境），而且作业会被改写成 `@dag`/`@task` 框架代码。
- **Temporal** 提供持久执行，但你的业务逻辑要迁移进它的 SDK 和编程模型。

你只是想把一些作业调度起来，结果却要多运维一套系统，而编排器反过来住进了它本该服务的代码里。

Dagu 把工作流结构当作配置，而不是代码。执行顺序、依赖、重试、调度和人工任务都写在一个与脚本放在一起的 YAML 文件里；运行它们的引擎只是一个进程：

```sh
  Traditional Orchestrator          Dagu
  ┌────────────────────────┐        ┌──────────────────┐
  │  Web Server            │        │                  │
  │  Scheduler             │        │  dagu start-all  │
  │  Worker(s)             │        │                  │
  │  PostgreSQL            │        └──────────────────┘
  │  Redis / RabbitMQ      │         Single binary.
  │  Python Runtime        │         Self-hosted.
  └────────────────────────┘         Adds scheduling, retries, and human tasks around existing automation.
    6+ services to manage
```

你的脚本从不导入编排器。删掉 YAML，它们和以前完全一样地运行。保留它，每次运行都会得到依赖图、重试、按步骤的日志、历史记录和一个 Web UI。

## 性能

Dagu 把状态存放在本地文件里，无需外部服务即可达到生产吞吐。

- **吞吐：** 单台机器每天可运行数千次工作流。实际容量取决于 CPU、内存、磁盘和工作流形态。
- **负载控制：** 队列、并发限制和资源限制控制同时执行多少次运行，以及在何处执行。
- **横向扩展：** 单节点不够时，Worker 可将执行分散到多台机器。

## 实际应用场景

| 场景 | Dagu 如何帮助 |
| --- | --- |
| ETL 与数据运维 | 把数据抽取脚本、SQL 查询、dbt 命令和数据处理手册变成可观测、持久执行的流水线。 |
| 遗留脚本与定时作业 | 把相互依赖的脚本变成可维护的 DAG，提供 UI、自动日志、重试和通知，取代难以排查的 cron 作业。 |
| 媒体转换 | 运行 `ffmpeg` 完成视频转码与格式转换。基于文件的状态让 Worker 并行执行重负载转换，既无单机瓶颈，也无需外部数据库。 |
| 基础设施与服务器自动化 | 通过 SSH 在远程服务器上执行任意命令或脚本，把日志、结果和通知集中在一处。 |
| GitHub 驱动的工作流 | 由 GitHub 事件触发工作流，在私有基础设施上运行自动化，无需把服务器暴露到公网。 |
| 容器与 Kubernetes 工作流 | 在工作流中把 Docker 容器和 Kubernetes Job 作为步骤运行，无需围绕容器另建控制面。 |
| 客户支持自动化 | 提供自助工作流，非工程团队无需升级到工程团队，即可执行诊断、数据库查询和例行运维。 |
| IoT 与边缘工作流 | 在贴近数据源的位置运行传感器轮询、本地 ML 推理、数据预处理、备份、离线同步和健康检查，并可通过 Web UI 查看。 |

## 快速开始

### 安装

**macOS/Linux：**

```sh
curl -fsSL https://raw.githubusercontent.com/dagucloud/dagu/main/scripts/installer.sh | bash
```

**Homebrew：**

```sh
brew install dagu
```

**npm：**

```sh
npm install -g --ignore-scripts=false @dagucloud/dagu
```

**Windows（安装程序）：**

下载并运行 [dagu-windows-amd64-setup.exe](https://github.com/dagucloud/dagu/releases/latest/download/dagu-windows-amd64-setup.exe)。

**Windows（PowerShell）：**

```powershell
irm https://raw.githubusercontent.com/dagucloud/dagu/main/scripts/installer.ps1 | iex
```

**Windows（Scoop）：**

```powershell
scoop bucket add dagu https://github.com/dagucloud/scoop-bucket
scoop install dagu
```

**Docker：**

```sh
docker run --rm -v ~/.dagu:/var/lib/dagu -p 8080:8080 ghcr.io/dagucloud/dagu:latest dagu start-all
```

> 该命令不会把宿主机的 Docker 守护进程暴露给 Dagu。使用 `container:` 或
> `action: docker.run` 的工作流需要按
> [容器步骤的 Docker 配置](https://docs.dagu.sh/getting-started/installation/docker#run-container-steps-when-dagu-runs-in-docker)进行设置。
> 挂载 Docker socket 会让工作流获得宿主机守护进程的控制权。

**Kubernetes（Helm）：**

```sh
helm repo add dagu https://dagucloud.github.io/dagu
helm repo update
helm install dagu dagu/dagu --set persistence.storageClass=<your-rwx-storage-class>
```

> 将 `<your-rwx-storage-class>` 替换为支持 `ReadWriteMany` 的 StorageClass。Chart 配置见 [charts/dagu/README.md](charts/dagu/README.md)。

脚本安装器会运行引导式向导，可将 Dagu 加入 PATH、设置为后台服务，并创建初始管理员账号。Windows 安装程序可将 Dagu 加入 PATH 并以 Windows 服务方式运行。Homebrew、npm、Scoop、Docker 和 Helm 安装不带向导。全部安装方式见[安装文档](https://docs.dagu.sh/getting-started/installation/)。

### 创建并运行工作流

在空目录中创建 `hello.yaml`：

```yaml
steps:
  - id: hello
    run: echo "hello from Dagu"
```

运行该工作流：

```sh
dagu start hello.yaml
```

### 启动服务端

在该目录下运行：

```sh
dagu start-all --dags .
```

打开 http://localhost:8080。若脚本安装器尚未创建管理员账号，请在首次启动时创建。

如果安装器已把 Dagu 设置为后台服务，它已经在运行（默认端口 8080），此时可从 UI 添加工作流，或把 `hello.yaml` 放入它的 DAGs 目录：脚本安装器会打印该目录路径，Windows 安装程序则为 `C:\ProgramData\Dagu\dags`。

## Dagu 的运行方式

Dagu 可运行在单台机器上，也可运行在平台为每次运行临时创建的 Worker 上，或运行在常驻的 Worker 上。三种方式均为自托管，同一份工作流 YAML 可在任意一种上运行。三者都可向 Dagu Console 上报，Dagu Console 会把你的服务端集中展示，并在工作流失败或服务端停止上报时发送邮件。详见[部署模型指南](https://docs.dagu.sh/overview/deployment-models)。

<table>
  <tr>
    <td width="50%" align="center" valign="top">
      <strong>单服务端</strong><br>
      <img src="../../assets/images/deployment-model-single-server.svg" width="100%" alt="单服务端：一台机器运行 dagu start-all；Dagu 服务端执行你的步骤，并把 DAG、运行历史和日志写入本地文件。">
    </td>
    <td width="50%" align="center" valign="top">
      <strong>临时 Worker</strong><br>
      <img src="../../assets/images/deployment-model-temporary-workers.svg" width="100%" alt="临时 Worker：你的启动器启动一个临时 Worker 运行 dagu start 并把状态写入共享卷；常驻的 Dagu 服务端读取同一个卷，两者之间无需网络通路。">
    </td>
  </tr>
  <tr>
    <td width="50%" align="center" valign="top">
      <strong>分布式 Worker</strong><br>
      <img src="../../assets/images/deployment-model-distributed-workers.svg" width="100%" alt="分布式 Worker：各主机上的 Worker 通过出站 gRPC 轮询 Dagu 服务端中的协调器，因此无需入站端口；服务端把状态、日志和产物写入 Dagu 数据目录。">
    </td>
    <td width="50%" align="center" valign="top">
      <strong>通过 Dagu Console 监控</strong><br>
      <img src="../../assets/images/deployment-model-console-monitoring.svg" width="100%" alt="通过 Dagu Console 监控：三台服务端（每种拓扑各一台）通过出站 HTTPS 向 Dagu Console 上报元数据；Dagu Console 集中展示它们，并在工作流失败或服务端停止上报时发送邮件，而日志、输出和密钥仍保留在各服务端上。">
    </td>
  </tr>
</table>

| 拓扑 | 执行方式 | 适用场景 |
|----------|-----------|----------|
| **单服务端** | `dagu start-all` 在单台机器的一个进程中运行服务端、调度器和步骤。 | 开发、单机定时负载、边缘作业和内部自动化。 |
| **临时 Worker** | Cloud Run Jobs、Kubernetes Job 或 CI 为每次运行创建一个 Worker，该 Worker 调用二进制文件并在运行结束后销毁。服务端从共享卷读取运行状态。 | 临时计算资源、作业之间归零的容量，以及你已在运维的启动器。 |
| **分布式 Worker** | 常驻的 Worker 通过 gRPC 轮询协调器，并按标签接收派发的工作。 | Docker 与私有网络步骤、热工具链，以及多台执行主机。 |

### 许可

- **社区版自托管：** 无需许可证密钥。服务端、存储、升级、网络和 Worker 均由你自行运维。可免费在 Dagu Console 中[监控一台服务端](#在一个地方监控所有服务端)。请从[安装指南](https://docs.dagu.sh/getting-started/installation/)开始。
- **自托管许可证：** 为 Dagu 增加 SSO、RBAC、审计日志、事件 SaaS 集成和[在 Dagu Console 中监控](#在一个地方监控所有服务端)。详见[自托管许可](https://dagu.sh/pricing#self-host)。

## 在一个地方监控所有服务端

把 Dagu 服务端接入 [Dagu Console](https://console.dagu.sh)，即可在一个地方查看全部服务端：哪些在正常上报、今天失败了什么、未处理的告警，以及每个工作流的运行次数与耗时趋势。工作流失败或恢复、以及服务端停止上报时会发送告警邮件。

<div align="center">
  <img src="../../assets/images/readme-console-overview.png" width="720" alt="Dagu Console 的「概览」页面，显示三台服务端中有两台在上报、今日失败数、包含一台已停止上报服务端的未处理告警，以及 7 天成功率。">
</div>

- **需主动开启：** 在管理员于**设置**中开启监控、或设置 `cloud.report: runs` 之前，服务端不会上报任何内容。
- **仅出站：** 服务端每 60 秒通过 HTTPS 上报一次；免费版每 5 分钟一次。无需入站端口，也无需 VPN。
- **仅元数据：** 运行状态、耗时和失败步骤名称。日志、输出、参数和密钥从不上报，服务端会展示它最后一次发送的确切 JSON。

无论能否连接到 Dagu Console，工作流都会继续在你的服务端上运行。监控功能处于 Beta 阶段。在 Dagu v2.19.2 及更高版本上，一台服务端可免费使用（限额较低）；Team 或 Pro 套餐，或试用期，可覆盖所有已授权服务端。详见[监控](https://docs.dagu.sh/overview/console-monitoring)。

## 核心特性

- **可观测性：** 共享工作流与调度，在 Web UI 中提供清晰的可视化、状态跟踪和日志。
- **不限语言：** 无需任何框架。可用 shell 命令、Docker 容器、Kubernetes Job、SQL 查询、HTTP 请求，以及通过官方和第三方 Dagu Action 接入的任何其他工具来定义工作流步骤。
- **构建型工作流：** 当命令和文件未变更时复用步骤结果。Dagu 还能从匹配的文件路径推断依赖。
- **可复现：** 借助固定版本的工具实现可复现运行，并在 Worker 上自动安装和缓存，无需在服务端或 Worker 上手工安装依赖。
- **人工任务：** 暂停工作流以等待确认或由运维人员输入内容，然后把结果提供给下游步骤。
- **密钥管理：** 内置密钥管理并安全遮蔽日志，防止凭据泄露到日志或 Web UI。
- **自托管：** 单个二进制文件，可运行于 Linux、macOS 和 Windows。执行能力可横向扩展到 Worker 集群。
- **权限控制：** 面向团队环境提供 RBAC 和 SSO，通过细粒度权限与审计日志控制谁能查看、运行和编辑工作流。
- **MCP Server：** 通过认证的 MCP 客户端可以查看工作流与运行、维护 Wiki 页面、应用变更并控制运行。

## 架构

单个二进制文件承载所有角色。各[部署模型](#dagu-的运行方式)的差异在于启动哪些角色、以及在何处启动。

- **服务端（Server）** 提供 Web UI 和 REST API。
- **调度器（Scheduler）** 负责 `schedule:` 并消费队列。
- **协调器（Coordinator）** 是 Worker 轮询的 gRPC 端点，同时持久化 Worker 上报的内容：运行状态、流式日志和产物。
- **Worker** 轮询协调器，在本地执行派发的运行并回报结果。按标签路由。
- `dagu start-all` 在一个进程中运行服务端、调度器和协调器。

设置 `DAGU_HEADLESS=true` 可在无 Web UI 的情况下运行，适用于所有拓扑，也适合 CI 或仅用 CLI 的环境。

```sh
Single server:

  ┌─────────────────────────────────────────┐
  │  dagu start-all                         │
  │  ┌───────────┐ ┌───────────┐ ┌────────┐ │
  │  │ HTTP / UI │ │ Scheduler │ │Executor│ │
  │  └───────────┘ └───────────┘ └────────┘ │
  │  File-based storage (logs, state, queue)│
  └─────────────────────────────────────────┘

Distributed workers:

  ┌────────────┐                   ┌────────────┐
  │ Scheduler  │                   │ HTTP / UI  │
  │            │                   │            │
  │ ┌────────┐ │                   └─────┬──────┘
  │ │ Queue  │ │  Dispatch (gRPC)        │ Dispatch / GetWorkers
  │ │(file)  │ │─────────┐               │ (gRPC)
  │ └────────┘ │         │               │
  └────────────┘         ▼               ▼
                    ┌─────────────────────────┐
                    │      Coordinator        │
                    │  ┌───────────────────┐  │
                    │  │ Dispatch Task     │  │
                    │  │ Store (pending/   │  │
                    │  │ claimed)          │  │
                    │  └───────────────────┘  │
                    └────────▲────────────────┘
                             │
                   Worker poll / task response
                   Heartbeat / ReportStatus /
                   StreamLogs (gRPC)
                             │
               ┌─────────────┴─────────────┐
               │             │             │
          ┌────┴───┐    ┌────┴───┐    ┌────┴───┐
          │Worker 1│    │Worker 2│    │Worker N│ Sandbox execution of DAGs
          │        │    │        │    │        │
          └────────┘    └────────┘    └────────┘

Temporary workers:

  ┌────────────┐   provisions   ┌──────────────┐
  │  Launcher  │───────────────▶│  dagu start  │
  │ Cloud Run  │                │  exits when  │
  │ K8s Job/CI │                │ the run ends │
  └────────────┘                └──────┬───────┘
                                       │ writes
                                       ▼
  ┌────────────┐     reads      ┌──────────────────┐
  │ Dagu server│◀───────────────│  Shared volume   │
  │  UI / API  │                │ dags/state/logs  │
  └────────────┘                └──────────────────┘

  No coordinator, and no network path between the two.
```

## 参数定义

工作流可定义参数，这些参数会在 Web UI 中渲染为带类型的输入表单，并可被步骤引用。

```yaml
params:
  - name: customer_id
    type: string
    description: Customer or account identifier
  - name: change_scope
    type: string
    description: What the repair is allowed to change
    enum:
      - metadata_only
      - permissions
      - full_account
    default: metadata_only
  - name: dry_run
    type: boolean
    default: true

steps:
  - id: extract
    run: >-
      ./scripts/extract.sh
      --customer "${params.customer_id}"
      --scope "${params.change_scope}"
      --dry-run="${params.dry_run}"
    retry_policy:
      limit: 3
      interval_sec: 30
```

<div align="center">
  <img src="../../assets/images/ui-params.png" width="720" alt="Dagu Web UI 中生成的参数输入表单">
</div>

## 工作流示例

### Docker 步骤

当 Dagu 本身运行在 Docker 中时，请先启用
[Docker 守护进程访问](https://docs.dagu.sh/getting-started/installation/docker#run-container-steps-when-dagu-runs-in-docker)
再使用容器步骤。

可直接在 YAML 中传入标准 `docker run` 选项，包括镜像、拉取策略、平台、卷挂载、工作目录和资源限制：

```yaml
resources:
  limits:
    cpu: 500m
    memory: 512Mi

steps:
  - id: report
    action: docker.run
    with:
      image: ghcr.io/acme/reporting:1.4.2
      pull: always
      platform: linux/amd64
      working_dir: /work
      volumes:
        - ~/orders:/work/data
      auto_remove: true
      command: python generate_report.py --input /work/data/orders.csv
```

全部配置项见 [Docker](https://docs.dagu.sh/step-types/docker) 和 [DAG 运行资源限制](https://docs.dagu.sh/writing-workflows/dag-run-resource-limits) 文档。

### 并行执行子 DAG

父 DAG 对多个目标调用同一个子 DAG，并限制子运行的并发数：

```yaml
steps:
  - id: patch
    action: dag.run
    with:
      dag: patch-host
      params:
        host: ${ITEM}
    parallel:
      items:
        - web-1.internal
        - web-2.internal
        - db-1.internal
      max_concurrent: 2

---

name: patch-host
params:
  - name: host
    type: string
ssh:
  user: deploy
  host: ${params.host}
steps:
  - id: apply
    run: apt-get update -q && apt-get upgrade -y
```

参数传递与分发选项见[子 DAG](https://docs.dagu.sh/writing-workflows/sub-dags)文档。

### SSH 远程执行

```yaml
ssh:
  user: deploy
  host: web-1.internal
  key: ~/.ssh/deploy_key

steps:
  - id: health
    run: curl -f http://localhost:8080/health
    retry_policy:
      limit: 3
      interval_sec: 10

  - id: restart
    run: systemctl restart myapp
    depends: health
```

认证与连接选项见 [SSH](https://docs.dagu.sh/step-types/ssh) 文档。

### 带重叠控制与补跑的调度

```yaml
schedule:
  - "0 */6 * * *"          # Every 6 hours
overlap_policy: skip       # Skip if previous run is still active
catchup_window: "5h"       # Catch up missed runs when scheduler is down for up to 5 hours

timeout_sec: 3600
handler_on:
  failure:
    run: notify-team.sh
  exit:
    run: cleanup.sh
```

全部选项见[调度](https://docs.dagu.sh/writing-workflows/scheduling)和[生命周期处理器](https://docs.dagu.sh/writing-workflows/lifecycle-handlers)文档。

### 重试与错误处理

```yaml
steps:
  - name: flaky-api-call
    run: curl -f https://api.example.com/data
    retry_policy:
      limit: 3
      interval_sec: 10
    continue_on:
      failure: true
```

重试策略与失败处理见[持久执行](https://docs.dagu.sh/writing-workflows/durable-execution)和[继续执行（Continue On）](https://docs.dagu.sh/writing-workflows/continue-on)文档。

## 更多工作流示例

### 并行执行

```yaml
steps:
  - id: extract
    run: ./extract.sh

  - id: transform_a
    run: ./transform_a.sh
    depends: extract

  - id: transform_b
    run: ./transform_b.sh
    depends: extract

  - id: load
    run: ./load.sh
    depends: [transform_a, transform_b]
```

```mermaid
%%{init: {'theme': 'base', 'themeVariables': {'background': '#18181B', 'primaryTextColor': '#fff', 'lineColor': '#888'}}}%%
graph LR
    A[extract] --> B[transform_a]
    A --> C[transform_b]
    B --> D[load]
    C --> D
    style A fill:#18181B,stroke:#22C55E,stroke-width:1.6px,color:#fff
    style B fill:#18181B,stroke:#22C55E,stroke-width:1.6px,color:#fff
    style C fill:#18181B,stroke:#22C55E,stroke-width:1.6px,color:#fff
    style D fill:#18181B,stroke:#3B82F6,stroke-width:1.6px,color:#fff
```

依赖、条件和重复执行见[控制流](https://docs.dagu.sh/writing-workflows/control-flow)文档。

### 复用未变更的结果

将其保存为 `workflow.yaml`：

```yaml
type: build
working_dir: .

steps:
  - id: uppercase
    inputs:
      - name: source
        path: source.txt
    outputs:
      - name: result
        path: uppercase.txt
    run: |
      #!/bin/sh
      tr '[:lower:]' '[:upper:]' < "${inputs.source}" > "${outputs.result}"
```

运行：

```sh
printf 'alpha\n' > source.txt
dagu start workflow.yaml
```

再次运行 `dagu start workflow.yaml`，Dagu 会复用 `uppercase.txt`。改动 `source.txt` 后该步骤会重新执行。`${outputs.result}` 是一个临时路径，命令成功后 Dagu 会将其发布为 `uppercase.txt`。

构建型工作流目前仅在本地运行。依赖推断与复用规则见[构建型工作流](https://docs.dagu.sh/writing-workflows/incremental-workflows)。

### 固定版本与缓存的外部工具

```yaml
tools:
  - jqlang/jq@jq-1.7.1

steps:
  - id: inspect
    run: jq --version

  - id: summarize
    action: python-script@v1
    with:
      input:
        rows: [42, 8]
      script: |
        return {"total": sum(input["rows"])}
```

Dagu 会在 DAG 运行前安装声明的可移植 CLI，将其暴露到宿主机命令步骤的 `PATH` 上，并在每个 Worker 上缓存。工具预置默认使用 [aqua](https://aquaproj.github.io/) 作为提供方；标准仓库会自动解析到最新的 aqua-registry 版本。当仅有发布标签不足以构成可靠保证时，可用 `package@version#sha256:<hex>` 固定具体的产物。更多细节见[工具](https://docs.dagu.sh/writing-workflows/tools)与 [Dagu Action](https://docs.dagu.sh/dagu-actions/) 文档。

### 第三方 Dagu Action

```yaml
params:
  - BUILD_ID

steps:
  - id: notify
    action: acme/dagu-action-notify@v1.2.0
    with:
      text: "Build ${params.BUILD_ID} finished"

  - id: audit
    depends: notify
    run: 'echo "Notification result: ${steps.notify.outputs.messageId}"'
```

第三方 Dagu Action 包在一个 `action:` 引用背后包含 DAG、清单、Schema 和辅助文件。详情见 [Dagu Action](https://docs.dagu.sh/dagu-actions/) 和[第三方 Action](https://docs.dagu.sh/dagu-actions/third-party)文档。

### 执行 Kubernetes Pod

```yaml
steps:
  - name: batch-job
    action: kubernetes.run
    with:
      namespace: production
      image: my-registry/batch-processor:latest
      resources:
        requests:
          cpu: "2"
          memory: "4Gi"
      command: ./process.sh
```

Job 配置选项见 [Kubernetes](https://docs.dagu.sh/step-types/kubernetes) 文档。

更多示例见[示例文档](https://docs.dagu.sh/writing-workflows/examples)。

## MCP

Dagu 内置 MCP Server，地址为 `http://localhost:8080/mcp`。MCP 客户端可以查看工作流与运行状态、维护 Dagu 内置 Wiki 页面、预览并应用 DAG 或 Wiki 页面变更，并在与 REST API 相同的认证边界内控制运行。

详见 [MCP 概览](https://docs.dagu.sh/mcp/)和[快速开始](https://docs.dagu.sh/mcp/quickstart)。

## 内置 Action

Dagu 内置的 Action 在 Dagu 进程内或所选 Worker 上运行。本地 shell 命令使用 `run:` 字段；结构化作业使用 `action:`。

| Action | 用途 |
|----------|---------|
| `run:` 字段 | 本地 shell 命令与脚本（bash、sh、PowerShell、自定义 shell） |
| `exec` | 不经 shell 解析直接执行进程 |
| `noop` | 仅输出或仅作审批的占位步骤 |
| `log.write` | 写入结构化日志消息 |
| `docker.run` / `container.run` | 运行容器，支持镜像仓库认证、卷挂载和资源限制 |
| `kubernetes.run` / `k8s.run` | 按命名空间、镜像和资源配置执行 Kubernetes Job |
| `ssh.run` | 通过 SSH 执行远程命令 |
| `sftp.upload` / `sftp.download` | 通过 SFTP 传输文件 |
| `http.request` | 发送带请求头、认证和请求体的 HTTP 请求 |
| `mcp.call` | 通过 Streamable HTTP 调用远程 MCP Server 上的工具 |
| `a2a.send` / `a2a.get_task` | 把任务委派给远程 A2A agent，并读取其状态与产物 |
| `chat.completion` | 执行一次 LLM 对话补全步骤 |
| `harness.run` | 运行外部编码 agent CLI，如 Claude Code、Codex、Gemini CLI、Cursor 和 DeepSeek Harness，或[托管的 OpenCode 会话](../../skills/dagu/references/harnesses.md#managed-opencode-sessions) |
| `browser.extract` / `browser.run` | 用自然语言动作、结构化提取和人工输入在本地 Chrome 中自动化网站 |
| `computer.extract` / `computer.run` | 用自然语言任务、屏幕提取和人工输入在 macOS 和 Windows Worker 上自动化桌面应用 |
| `postgres.query` / `postgres.import` | PostgreSQL 查询与导入 |
| `sqlite.query` / `sqlite.import` | SQLite 查询与导入 |
| `clickhouse.query` | 通过 HTTP 接口执行 ClickHouse 查询与语句 |
| `redis.<operation>` | Redis 命令、管道和 Lua 脚本 |
| `s3.upload` / `s3.download` / `s3.list` / `s3.delete` | 上传、下载、列出和删除 S3 对象 |
| `file.stat` / `file.read` / `file.write` / `file.copy` / `file.move` / `file.delete` / `file.mkdir` / `file.list` | 无需 shell 命令的本地文件操作 |
| `artifact.write` / `artifact.read` / `artifact.list` | 写入、读取和列出 DAG 运行产物 |
| `state.get` / `state.set` / `state.delete` / `state.list` / `state.diff` | 跨 DAG 运行的持久化 JSON 状态 |
| `data.convert` / `data.pick` | 转换和选取结构化数据 |
| `jq.filter` | 使用 jq 表达式做 JSON 转换 |
| `js.run` | 在内嵌沙箱中执行 JavaScript 转换，无需 Node.js |
| `archive.create` / `archive.extract` / `archive.list` | 创建、解压和列出 zip/tar 归档 |
| `wait.duration` / `wait.until` / `wait.file` / `wait.http` | 等待时间、文件状态或 HTTP 就绪 |
| `human.task` | 等待确认或运维人员输入后，下游步骤才继续 |
| `mail.send` | 通过 SMTP 发送邮件 |
| `mail.search` | 在 IMAP 或 Gmail 邮箱中查找邮件 |
| `mail.organize` | 标记、移动、归档或将邮件移入回收站 |
| `xlsx.read` / `xlsx.info` / `xlsx.list_sheets` | 无需电子表格应用即可读取带类型的行并描述 `.xlsx` 工作簿 |
| `xlsx.write` / `xlsx.append` / `xlsx.update_rows` | 写入报表、追加行，并把逐行结果写回工作簿 |
| `xlsx.validate` / `xlsx.write_cells` / `xlsx.sheet` / `xlsx.convert` | 按规则校验行、填写模板单元格与公式、管理工作表，并把工作表导出为 CSV、JSON 或 JSONL |
| `xlsx.extract` | 从表单式工作表中读取字段：由模型指定单元格，引擎读取其带类型的值；相同指令与字段的既有版式会直接从缓存读取，不再调用模型 |
| `template.render` | 通过模板渲染生成文本 |
| `router.route` | 基于取值和模式的条件步骤路由 |
| `dag.run` | 带参数和依赖地把另一个 DAG 作为子工作流调用 |
| `dag.enqueue` | 异步把另一个 DAG 入队，入队后继续执行 |
| `git.checkout` | 克隆或更新 Git 仓库 |
| `outputs.write` | 为调用方发布 DAG 或 Dagu Action 的输出 |

## 自定义 Action

自定义 Action 是用顶层 `actions` 字段定义的内联可复用封装。它们在 DAG 加载时展开为内置 Action，因此可以把常见的 shell、HTTP、SQL 或其他模式封装在带校验输入的强类型接口之后。

```yaml
actions:
  webhook.send:
    input_schema:
      type: object
      additionalProperties: false
      required: [url, text]
      properties:
        url:
          type: string
        text:
          type: string
    template:
      action: http.request
      with:
        method: POST
        url: '{{ .input.url }}'
        headers:
          Content-Type: application/json
        body: |
          {"text": {{ json .input.text }}}

steps:
  - action: webhook.send
    with:
      url: https://hooks.example.com/ops
      text: deploy complete
```

`actions`、`action` 和 `run` 字段的确切行为见[自定义 Action](https://docs.dagu.sh/dagu-actions/custom)和 [YAML 规范](https://docs.dagu.sh/writing-workflows/yaml-specification)。

## 官方 Dagu Action

Dagu Action 是维护在 `dagucloud` GitHub 组织下的官方 Action 包。它们与第三方 Action 包使用相同的 Action 包运行时，但调用方使用简写 `action: name@version`。

| Dagu Action | 用途 |
|-------------|---------|
| `node-script@v1` | 使用 Action 自带的 Node.js 运行小型 JavaScript 转换或胶水代码 |
| `python-script@v1` | 使用 Action 自带的 Python 及可选依赖运行小型 Python 转换或胶水代码 |
| `dbt@v1` | 使用 Action 自带的 Python 与适配器依赖运行 dbt Core 命令 |
| `duckdb@v1` | 通过 DuckDB CLI 运行 DuckDB SQL，无需把 DuckDB 加入核心二进制 |
| `ffmpeg@v1` | 运行 FFmpeg 转换、转码、探测和流处理任务 |
| `github-cli@v1` | 通过 `gh` 运行 GitHub issue、Pull Request、release、仓库和 API 自动化 |
| `rclone@v1` | 通过 rclone 运行可移植的复制、同步、校验、列举和存储管理任务 |

版本为必填项。请把生产工作流固定到版本标签或 commit SHA。当前 Dagu Action 列表与确切的输入/输出契约见[官方 Dagu Action](https://docs.dagu.sh/dagu-actions/official)。

非官方包请使用[第三方 Action](https://docs.dagu.sh/dagu-actions/third-party)，例如 `action: owner/repo@version`。它们包含 `dagu-action.yaml` 清单和 DAG 入口，以子 DAG 方式运行；引用解析后会作为工作区打包文件传输到分布式 Worker。包布局与引用格式见相关文档。

## 安全与访问控制

### 认证

Dagu 支持三种顶层认证模式，通过 `DAGU_AUTH_MODE` 配置：

- **`none`**：不进行认证
- **`basic`**：HTTP Basic 认证
- **`builtin`**：基于 JWT 的认证，支持用户管理、API 密钥、按 DAG 的 Webhook 令牌，以及可选的 OIDC/SSO 集成

### 基于角色的访问控制

使用 `builtin` 认证时，由五种角色控制访问：

| 角色 | 能力 |
|------|-------------|
| `admin` | 完全访问，包括用户管理 |
| `manager` | 创建、编辑、删除、运行、停止 DAG；查看审计日志 |
| `developer` | 创建、编辑、删除、运行、停止 DAG |
| `operator` | 仅运行和停止 DAG（不可编辑） |
| `viewer` | 只读访问 |

API 密钥可独立分配角色。审计日志会记录所有操作。

### TLS 与密钥

- HTTP 服务端的 TLS（`DAGU_CERT_FILE`、`DAGU_KEY_FILE`）
- 协调器/Worker 之间 gRPC 通信的双向 TLS（`DAGU_PEER_CERT_FILE`、`DAGU_PEER_KEY_FILE`、`DAGU_PEER_CLIENT_CA_FILE`）
- 密钥管理支持环境变量、文件、Kubernetes Secret、[HashiCorp Vault](https://www.vaultproject.io/) 和云厂商密钥存储

### 生产环境加固

对于自托管的生产部署，请把网络暴露面与执行边界作为首要控制手段：

- 任何共享或暴露于网络的实例都应优先使用 `auth.mode: builtin`。仅在简单的私有环境中使用 `basic`，除隔离的本地开发外不要使用 `none`。
- 除非指标端点只能从可信私有网络访问，否则保持 `metrics: private`。
- 尽量把 Dagu 绑定到回环地址或私有网卡。如果必须使用 `0.0.0.0`，请置于可信反向代理、TLS 和网络层访问控制之后。
- 除非实例仅限管理员使用且范围严格受限，否则保持 `terminal.enabled: false`。
- 在分布式部署中，当协调器与 Worker 跨主机或跨网络通信时，设置 `peer.insecure=false` 并配置对等 TLS。
- 把 Docker socket 挂载、root 容器和宿主机级执行器视为对底层机器的特权访问。

面向运维人员的指导见[服务端配置](https://docs.dagu.sh/server-admin/configuration)、[Docker 部署](https://docs.dagu.sh/server-admin/deployment/docker)和[分布式执行](https://docs.dagu.sh/server-admin/distributed/)。

## 可观测性

### Prometheus 指标

Dagu 暴露兼容 Prometheus 的指标：

- `dagu_info`：构建信息（版本、Go 版本）
- `dagu_uptime_seconds`：服务端运行时长
- `dagu_dag_runs_total`：按状态统计的 DAG 运行总数
- `dagu_dag_runs_total_by_dag`：每个 DAG 的运行次数
- `dagu_dag_run_duration_seconds`：运行耗时的直方图
- `dagu_dag_runs_currently_running`：当前活跃的 DAG 运行
- `dagu_dag_runs_queued_total`：已入队的运行
- `dagu_workers_registered`：已注册的分布式 Worker
- `dagu_worker_info`：以键/值元数据形式呈现的 Worker 心跳标签
- `dagu_worker_heartbeat_timestamp_seconds`：最后一次 Worker 心跳的时间戳
- `dagu_worker_health_status`：按心跳新鲜度计算的 Worker 健康状态
- `dagu_worker_pollers`：按状态统计的 Worker 轮询器容量
- `dagu_worker_running_tasks`：每个 Worker 正在运行的任务数
- `dagu_worker_oldest_running_task_age_seconds`：每个 Worker 上最早运行任务的已运行时长

### Dagu Console 监控

已接入的服务端可把健康状态和运行状态上报给 Dagu Console，从而跨服务端集中查看、观察趋势并接收告警邮件。详见[在一个地方监控所有服务端](#在一个地方监控所有服务端)。

### 结构化日志

支持 JSON 或文本格式日志（`DAGU_LOG_FORMAT`）。日志按运行存储，并按步骤分别捕获 stdout/stderr。

### 通知

- 通过 SMTP 在 DAG 成功、失败或进入等待状态时发送邮件通知
- 按 DAG 的 Webhook 端点，使用令牌认证
- 投递需要事件存储、通知存储和可写的通知状态存储

从全局或工作区 `base.yaml` 继承的 SMTP 配置不再写入新的运行快照（`dag.json`）。重试、重启和排队中的运行使用当前的基础 SMTP 配置。移除该配置会禁用邮件通知，除非原始 DAG 自身定义了 SMTP。其他基础设置和原始 DAG YAML 仍会被捕获。未捕获基础配置的运行会完整使用当前基础配置；显式捕获为空配置的运行只会重新加载 SMTP。

直接写在 DAG YAML 中的 SMTP、存储在 `env` 中的值、分布式任务载荷和工作区打包文件仍会保留。已有历史文件和备份不会被重写。请同时升级所有读取运行快照的进程（CLI、API 和调度器），以便重试时能够重新加载基础 SMTP。

按作用域限定的通知路由在 v2.11.0-v2.11.2 中失效，请使用 v2.11.3 或更高版本。

## 产物

![暗色模式下的产物浏览器](../../assets/images/readme-artifacts-dark.png)

Dagu 运行可在值解析字段中向 `${context.paths.artifacts_dir}` 写入任意文件，`DAG_RUN_ARTIFACTS_DIR` 也会暴露给步骤进程。Dagu 把这些文件按运行存储为产物。在 Web UI 中，运维人员可浏览文件树、就地预览 Markdown、文本和图片文件，并在需要原始文件时下载任意产物。

这适用于生成的报表、截图、图表、导出的 JSON 或 CSV 文件，以及其他不适合简单键/值输出的内容。

产物浏览器的完整流程与截图见[产物文档](https://docs.dagu.sh/writing-workflows/artifacts)和 [Web UI 指南](https://docs.dagu.sh/overview/web-ui)。

## 调度与可靠性

- **Cron 调度**，支持时区，每个 DAG 可配置多个调度条目
- **重叠策略**：`skip`（默认，上一次运行仍活跃时跳过）、`all`（全部入队）、`latest`（只保留最近一次）
- **补跑调度**：调度器停机期间错过的周期会自动补跑
- **僵尸检测**：识别并处理停滞的 DAG 运行（间隔可配置，默认 45s）
- **重试策略**：按步骤重试，可配置次数、间隔和退出码过滤
- **人工任务**：在本地或分布式 Worker 上暂停根 DAG 运行，等待确认或经 Schema 校验的运维输入，然后把表单值提供给下游步骤
- **生命周期钩子**：`onInit`、`onSuccess`、`onFailure`、`onAbort`、`onExit`、`onWait`
- **前置条件**：依据 shell 命令结果决定是否执行 DAG 或步骤
- **高可用**：调度器锁配合过期检测实现故障转移

## 分布式执行

[分布式 Worker](#dagu-的运行方式)拓扑的运维细节：

- **协调器**：管理任务分发、Worker 注册和健康监控的 gRPC 服务端
- **Worker**：以出站方式轮询协调器，在本地执行 DAG，并回报状态、日志和产物。无需入站端口
- **Worker 标签**：依据标签把 DAG 路由到特定 Worker（例如 `gpu=true`、`region=us-east-1`）
- **健康检查**：协调器和 Worker 提供 HTTP 健康端点，便于与负载均衡集成
- **队列系统**：基于文件的持久化队列，并发上限可配置

```sh
# Start coordinator
dagu coordinator --coordinator.host=0.0.0.0 --coordinator.advertise=coordinator.internal

# Start workers (on separate machines)
DAGU_WORKER_COORDINATORS=coordinator.internal:50055 \
  DAGU_WORKER_LABELS=gpu=true,memory=64G dagu worker
```

配置细节见[分布式执行文档](https://docs.dagu.sh/server-admin/distributed/)。

## CLI 参考

| 命令 | 说明 |
|---------|-------------|
| `dagu start <dag>` | 执行 DAG |
| `dagu start-all` | 启动 HTTP 服务端 + 调度器 + 协调器 |
| `dagu server` | 仅启动 HTTP 服务端 |
| `dagu scheduler` | 仅启动调度器 |
| `dagu coordinator` | 启动协调器（分布式模式） |
| `dagu worker` | 启动 Worker（分布式模式） |
| `dagu stop <dag>` | 停止正在运行的 DAG |
| `dagu restart <dag>` | 重启 DAG |
| `dagu retry --run-id=<run-id> <dag>` | 重试失败的运行 |
| `dagu human-task complete --run-id=<run-id> --step=<id> <dag>` | 完成等待中的人工任务 |
| `dagu dry <dag>` | 试运行：显示将执行的内容 |
| `dagu status <dag>` | 显示 DAG 运行状态 |
| `dagu history <dag>` | 显示执行历史 |
| `dagu validate <dag>` | 校验 DAG YAML |
| `dagu enqueue <dag>` | 把 DAG 加入执行队列 |
| `dagu dequeue <queue-name> [--dag-run=<dag>:<run-id>]` | 从队列中移除一个 DAG 运行 |
| `dagu cleanup <dag>` | 清理旧的运行数据 |
| `dagu version` | 显示版本 |

该表列出最常用的命令。二进制文件共提供 36 个命令，还包括 `exec`、`ls`、`ps`、`rm`、`prune-artifacts`、`sync`、`schema`、`example`、`config`、`profile`、`context`、`license`、`upgrade` 和 `completion`；运行 `dagu --help` 或查看 [CLI 参考](https://docs.dagu.sh/getting-started/cli)可了解全部命令。

## 环境变量

**优先级：** 命令行参数 > 环境变量 > 配置文件（`~/.config/dagu/config.yaml`）

### 服务端

| 变量 | 默认值 | 说明 |
|----------|---------|-------------|
| `DAGU_HOST` | `127.0.0.1` | 绑定地址 |
| `DAGU_PORT` | `8080` | HTTP 端口 |
| `DAGU_BASE_PATH` | - | 反向代理的基础路径 |
| `DAGU_HEADLESS` | `false` | 不启动 Web UI 运行 |
| `DAGU_TZ` | - | 时区（例如 `Asia/Tokyo`） |
| `DAGU_LOG_FORMAT` | `text` | `text` 或 `json` |
| `DAGU_CERT_FILE` | - | TLS 证书 |
| `DAGU_KEY_FILE` | - | TLS 私钥 |
| `DAGU_CORS_ALLOWED_ORIGINS` | - | 允许的 CORS 来源，以逗号分隔（例如 `https://app.example.com`）。未设置时禁用跨源浏览器访问。精确来源会启用凭据。显式设置为 `*` 允许所有来源但不带凭据，并会产生一条安全警告。 |
| `DAGU_IP_ACCESS_ALLOWED_IPS` | - | 允许访问 HTTP 服务端的 IPv4/IPv6 地址与 CIDR 段，以逗号分隔。为空则禁用过滤。 |
| `DAGU_IP_ACCESS_TRUSTED_PROXIES` | - | 允许提供转发客户端 IP 请求头的代理地址与 CIDR 段，以逗号分隔。 |
| `DAGU_PUBLIC_URL` | - | 用于生成链接的外部 Web UI URL，包括通知和事件中的 DAG 运行链接 |
| `DAGU_SERVER_METRICS` | `private` | 指标端点访问权限：`private` 或 `public` |
| `DAGU_TERMINAL_ENABLED` | `false` | 是否启用基于 Web 的终端 |
| `DAGU_DEFAULT_SHELL` | 先 `$SHELL`，再 `sh` | 命令步骤的默认 shell |
| `DAGU_ENV_PASSTHROUGH_PREFIXES` | - | 转发给步骤执行的环境变量前缀，以逗号分隔 |
| `DAGU_DEBUG` | - | 是否启用调试模式 |

等价的 YAML 配置会保护所有 HTTP 路由，包括健康检查、指标、Webhook、SSE、终端和 MCP：

```yaml
ip_access:
  allowed_ips:
    - 203.0.113.10
    - 10.0.0.0/8
  trusted_proxies:
    - 127.0.0.1
    - 10.42.0.0/16
```

只有当直接对端匹配 `trusted_proxies` 时才会使用转发地址。代理必须移除客户端自带的转发请求头，并设置或追加经核验的客户端地址。可信代理范围应尽量收窄。代理认证（`auth.proxy`）仅接受来自 `trusted_proxies` 的身份请求头；该列表为空时，仅接受来自回环对端的身份请求头。

### 路径

| 变量 | 默认值 | 说明 |
|----------|---------|-------------|
| `DAGU_HOME` | - | 覆盖所有路径默认值 |
| `DAGU_DAGS_DIR` | `~/.config/dagu/dags` | DAG 定义目录 |
| `DAGU_DAG_DISCOVERY_RECURSIVE` | `false` | 是否在子目录中发现 DAG |
| `DAGU_DAG_DISCOVERY_SYMLINKS` | `false` | 是否包含递归文件符号链接并允许指向外部目标 |
| `DAGU_DAG_DISCOVERY_SKIP_DIRECTORIES` | - | DAGs 目录下直接被递归发现跳过的目录，以逗号分隔 |
| `DAGU_LOG_DIR` | `~/.local/share/dagu/logs` | 日志文件 |
| `DAGU_DATA_DIR` | `~/.local/share/dagu/data` | 应用状态 |
| `DAGU_SUSPEND_FLAGS_DIR` | `{DAGU_DATA_DIR}/suspend` | DAG 暂停标志 |
| `DAGU_TOOLS_DIR` | `{DAGU_DATA_DIR}/tools` | 受管 DAG 工具缓存 |
| `DAGU_DAG_STATE_DIR` | `{DAGU_DATA_DIR}/dag-state` | 持久化 DAG 状态文件 |
| `DAGU_DAG_RUN_WORK_DIR` | `{DAGU_DATA_DIR}/dag-run-work` | 每次运行的工作目录 |
| `DAGU_BASE_CONFIG` | - | 应用于所有 DAG 的共享基础配置 |

暂停标志默认位于 `paths.data_dir/suspend`。显式设置的 `paths.suspend_flags_dir`（包括环境变量和旧版配置键）会保留其配置位置，并禁用旧版回退与迁移。位于 `data_dir` 之外的路径会产生警告，因为所有服务端和调度器进程必须共享同一份暂停状态。

使用默认路径时，旧默认目录中的标志仍可读取。调度器在获得领导权后、处理运行之前会把它们复制到 `data_dir/suspend`。启动过程会保留原始标志。暂停 DAG 时会先写入新标志再删除旧版标志；恢复时两者都会删除。迁移与状态变更在各进程之间串行化。

升级期间，请让服务端和调度器都能访问相同的旧版标志；先协调好各主机私有的标志目录。在变更暂停状态之前，先把所有进程一起升级。不支持已升级进程与仍写入旧版标志的旧进程并行运行。在调度器迁移完成之前，请把旧版目录纳入备份。回滚时，需显式配置旧版本使用新的共享暂停目录。

在 `config.yaml` 中设置每次运行的工作根目录，或使用上文对应的环境变量：

```yaml
paths:
  dag_run_work_dir: /mnt/dagu/dag-run-work
```

`DAGU_DAG_RUN_WORK_DIR` 为 Dagu 进程配置该根目录。工作流代码应使用运行时提供的 `DAG_RUN_WORK_DIR` 变量获取分配给它的每次运行目录，而不是在 DAG 运行历史之下自行拼接路径。

共享 DAG 运行的进程必须使用相同的工作根目录。

仅备份部分数据子目录时，必须同时包含 `paths.dag_runs_dir` 和 `paths.dag_run_work_dir`。备份完整的 `paths.data_dir` 会包含这两个默认位置。Helm Chart 默认的 `/data/dag-run-work` 路径使用已有的 `/data` 卷，无需额外卷。

升级共享持久工作根目录的部署时，不要让新旧版本 Dagu 并发执行同一次运行：先排空或停止进程，一起升级，然后再恢复执行。否则混版本进程可能为同一次运行分别选择旧的嵌套目录和新的独立目录。

递归发现也可在 `config.yaml` 中启用：

```yaml
dag_discovery:
  recursive: true
```

它会扫描 `paths.dags_dir`，排除 `workspaces/`、`skills/`、点目录和符号链接。根目录下的 `skills/` 保留给技能目录，其中的 DAG 文件不会被列出或调度；在不区分大小写的文件系统上（例如 macOS 和 Windows 的默认配置），根目录的 `Skills/` 也会被排除。文件名主干和生效的 DAG 名称都必须唯一，且按大小写敏感方式比较；冲突文件在冲突解决前会被排除。`paths.alt_dags_dir` 仍仅用于查找。

设置 `dag_discovery.symlinks: true`（或
`DAGU_DAG_DISCOVERY_SYMLINKS=true`）可将 YAML 文件符号链接纳入递归发现，
并允许目标位于 `paths.dags_dir` 之外的 YAML 文件符号链接。符号链接目录始终不会被遍历。外部目标可以查看、调度和运行，但无法通过 Dagu 更新、删除或重命名。未开启该选项时，目标仍位于 `paths.dags_dir` 内的顶层 YAML 文件符号链接照常可用。将 `paths.dags_dir` 本身配置为符号链接同样受支持。

设置 `dag_discovery.skip_directories` 可让 `paths.dags_dir` 下的直接子目录不参与递归发现，例如子 DAG 树或构建输出。其中的 DAG 不会被列出、调度或监视，但父 DAG 仍可按路径运行它们。条目为大小写敏感的目录名，因此 `jobs` 只跳过 `jobs/`，不跳过 `team/jobs/`。

```yaml
dag_discovery:
  recursive: true
  skip_directories: [jobs, build]
```

### 认证

| 变量 | 默认值 | 说明 |
|----------|---------|-------------|
| `DAGU_AUTH_MODE` | `builtin` | `none`、`basic` 或 `builtin` |
| `DAGU_AUTH_BASIC_USERNAME` | - | Basic 认证用户名 |
| `DAGU_AUTH_BASIC_PASSWORD` | - | Basic 认证密码 |
| `DAGU_AUTH_TOKEN_SECRET` | （自动） | JWT 签名密钥 |
| `DAGU_AUTH_TOKEN_TTL` | `24h` | JWT 令牌有效期（最大 `8760h` / 365 天） |
| `DAGU_AUTH_BUILTIN_INITIAL_ADMIN_USERNAME` | - | 启动时自动创建首个管理员（需同时提供密码变量） |
| `DAGU_AUTH_BUILTIN_INITIAL_ADMIN_PASSWORD` | - | 自动创建的管理员密码（至少 8 个字符） |
| `DAGU_LICENSE_KEY` | - | 已授权自托管特性的许可证密钥 |

OIDC 变量：`DAGU_AUTH_OIDC_CLIENT_ID`、`DAGU_AUTH_OIDC_CLIENT_SECRET`、`DAGU_AUTH_OIDC_ISSUER`、`DAGU_AUTH_OIDC_SCOPES`、`DAGU_AUTH_OIDC_WHITELIST`、`DAGU_AUTH_OIDC_AUTO_SIGNUP`、`DAGU_AUTH_OIDC_DEFAULT_ROLE`、`DAGU_AUTH_OIDC_ALLOWED_DOMAINS`。

认证、远程节点、Git 同步和 Vault 的密钥也可从文件读取，例如挂载的 Kubernetes 或 Docker Secret。每个对应的密钥键都有一个 `_file` 键，每个密钥变量都有一个 `_FILE` 变量，用于指定文件：`DAGU_AUTH_BASIC_PASSWORD_FILE`、`DAGU_AUTH_TOKEN_SECRET_FILE`、`DAGU_AUTH_BUILTIN_INITIAL_ADMIN_PASSWORD_FILE`、`DAGU_AUTH_OIDC_CLIENT_SECRET_FILE`、`DAGU_GITSYNC_AUTH_TOKEN_FILE`、`DAGU_GITSYNC_AUTH_SSH_PASSPHRASE_FILE` 和 `DAGU_SECRETS_VAULT_TOKEN_FILE`；`remote_nodes` 条目则使用 `basic_auth_password_file` 和 `auth_token_file`。Dagu 在启动时读取文件，而不是在使用密钥时读取，并会去除行尾字符。同时设置非空密钥与其 `_file` 形式，或指定无法读取或为空的文件，会导致启动终止。`tunnel.tailscale.auth_key` 和 `license.key` 没有 `_file` 形式。

### 调度器

| 变量 | 默认值 | 说明 |
|----------|---------|-------------|
| `DAGU_SCHEDULER_PORT` | `8090` | 健康检查端口 |
| `DAGU_SCHEDULER_ZOMBIE_DETECTION_INTERVAL` | `45s` | 僵尸运行检测间隔（`0` 表示禁用） |
| `DAGU_SCHEDULER_LOCK_STALE_THRESHOLD` | `30s` | 高可用锁过期阈值 |
| `DAGU_QUEUE_ENABLED` | `true` | 是否启用队列系统 |
| `DAGU_SIGNAL_PROPAGATION` | `false` | 是否把服务端或调度器收到的关闭信号（`SIGINT`/`SIGTERM`）转发给它启动的、正在运行的 DAG 运行子进程组 |

### 协调器 / Worker

| 变量 | 默认值 | 说明 |
|----------|---------|-------------|
| `DAGU_COORDINATOR_HOST` | `127.0.0.1` | 协调器绑定地址 |
| `DAGU_COORDINATOR_PORT` | `50055` | 协调器 gRPC 端口 |
| `DAGU_COORDINATOR_HEALTH_PORT` | `8091` | 协调器健康检查端口 |
| `DAGU_WORKER_ID` | - | Worker 实例 ID |
| `DAGU_WORKER_MAX_ACTIVE_RUNS` | `100` | 每个 Worker 的最大并发运行数 |
| `DAGU_WORKER_HEALTH_PORT` | `8092` | Worker 健康检查端口 |
| `DAGU_WORKER_SHUTDOWN_TIMEOUT` | `60s` | 收到 `SIGINT`/`SIGTERM` 的 Worker 在取消正在运行的 DAG 运行之前，为它们排空的时间（`0` 表示不限时等待）。请把进程管理器的停止超时至少设置为其值加 `15s`：systemd 的 `TimeoutStopSec` 默认为 `90s`，`docker stop` 默认为 `10s`，Kubernetes 的 `terminationGracePeriodSeconds` 默认为 `30s` |
| `DAGU_WORKER_LABELS` | - | Worker 标签（`key=value,key=value`），转为小写；标签非法的 Worker 不会启动。`os` 和 `arch` 为内置标签，不可覆盖 |
| `DAGU_COORDINATOR_ADVERTISE` | 自动探测的主机名 | 在服务注册表中公布的地址 |
| `DAGU_WORKER_COORDINATORS` | - | `dagu worker` 所需的协调器地址（`host:port,...`） |

### 对等 TLS（gRPC）

| 变量 | 默认值 | 说明 |
|----------|---------|-------------|
| `DAGU_PEER_CERT_FILE` | - | 对等 TLS 证书 |
| `DAGU_PEER_KEY_FILE` | - | 对等 TLS 私钥 |
| `DAGU_PEER_CLIENT_CA_FILE` | - | 用于客户端校验的 CA |
| `DAGU_PEER_INSECURE` | 未设置 | 对协调器的调用：`true` 使用 h2c；`false` 仅使用 TLS；未设置时，若已知其 CA 则使用内置 TLS，否则使用 h2c |
| `DAGU_PEER_SKIP_TLS_VERIFY` | - | 跳过 TLS 证书校验 |

### Git 同步

Git 同步会把 Git 跟踪的辅助文件复制到 DAGs 目录。工作流和 Wiki 文件保持原有处理方式；每个 `calendars/<name>.yaml` 文件会作为日历同步到 `paths.calendars_dir`，包括此前作为 DAG 同步过的文件（更深路径和其他扩展名保持原有处理）。辅助文件 ID 包含其扩展名，并保留可执行位。在 Windows 上，由于无法检测本地的可执行位变更，Git 同步在发布时保留仓库中的模式。

| 变量 | 默认值 | 说明 |
|----------|---------|-------------|
| `DAGU_GITSYNC_ENABLED` | `false` | 是否启用 Git 同步 |
| `DAGU_GITSYNC_REPOSITORY` | - | 仓库 URL |
| `DAGU_GITSYNC_BRANCH` | `main` | 要同步的分支 |
| `DAGU_GITSYNC_AUTH_TYPE` | `token` | `token` 或 `ssh` |
| `DAGU_GITSYNC_AUTH_TOKEN` | - | 用于 HTTPS 认证的个人访问令牌 |
| `DAGU_GITSYNC_AUTH_SSH_KEY_PATH` | - | SSH 私钥路径 |
| `DAGU_GITSYNC_AUTOSYNC_ENABLED` | `false` | 是否启用周期性自动拉取 |
| `DAGU_GITSYNC_AUTOSYNC_INTERVAL` | `300` | 同步间隔（秒） |

这些表格覆盖了大多数部署会用到的变量。完整参考列出约 180 个 `DAGU_*` 变量，包括 SSE、隧道、UI、监控、审计和密钥提供方设置：见[配置参考](https://docs.dagu.sh/server-admin/reference)。

## 内嵌 Go API（实验性）

Go 应用可以导入 Dagu，并从宿主进程启动 DAG 运行：

```go
import "github.com/dagucloud/dagu/v2"
```

```go
engine, err := dagu.New(ctx, dagu.Options{
	HomeDir: "/var/lib/myapp/dagu",
})
if err != nil {
	return err
}
defer engine.Close(context.Background())

run, err := engine.RunYAML(ctx, []byte(`
params:
  - MESSAGE
steps:
  - name: hello
    run: echo "${params.MESSAGE}"
`), dagu.WithParams(map[string]string{
	"MESSAGE": "hello from the host app",
}))
if err != nil {
	return err
}

status, err := run.Wait(ctx)
if err != nil {
	return err
}
fmt.Println(status.Status)
```

内嵌 API 处于实验阶段，可能发生变化。详见[内嵌 API 文档](https://docs.dagu.sh/embedding/go-api)和 [examples/embedded](examples/embedded/)。

## 社区

- [Discord](https://discord.gg/gpahPUjGRk)：问题与讨论
- [GitHub Issues](https://github.com/dagucloud/dagu/issues)：Bug 报告与功能请求
- [X](https://x.com/dagucockpit)

## 开发

**前提条件：** [Go（最新稳定版）](https://go.dev/doc/install)、[Node.js（最新稳定版）](https://nodejs.org/en/download/)、[pnpm](https://pnpm.io/installation)

```sh
git clone https://github.com/dagucloud/dagu.git && cd dagu
make build    # Build frontend + Go binary
make test     # Run tests with race detection
make lint     # Run golangci-lint
```

进行本地 UI 开发时，在仓库根目录运行 `make run-server`，然后参照
[`ui/README.md`](ui/README.md)。面向人的仓库导图见
[`ARCHITECTURE.md`](ARCHITECTURE.md)，首个聚焦 PR 的流程与
代码规范见 [`CONTRIBUTING.md`](CONTRIBUTING.md)。

## 致谢

<div align="center">
  <h3>高级赞助者</h3>
  <a href="https://slashbinlabs.com/">
    <img src="https://wsrv.nl/?url=https%3A%2F%2Fslashbinlabs.com%2Flogo.png&w=150&h=150&fit=cover&mask=circle" width="100" height="100" alt="/bin labs">
  </a>

  <h3>支持者</h3>
  <p align="center">
    <a href="https://github.com/gyger">
      <img src="https://wsrv.nl/?url=https%3A%2F%2Fgithub.com%2Fgyger.png&w=128&h=128&fit=cover&mask=circle" width="50" alt="@gyger">
    </a>
    <a href="https://github.com/disizmj">
      <img src="https://wsrv.nl/?url=https%3A%2F%2Fgithub.com%2Fdisizmj.png&w=128&h=128&fit=cover&mask=circle" width="50" alt="@disizmj">
    </a>
    <a href="https://github.com/Arvintian">
      <img src="https://wsrv.nl/?url=https%3A%2F%2Fgithub.com%2FArvintian.png&w=128&h=128&fit=cover&mask=circle" width="50" alt="@Arvintian">
    </a>
    <a href="https://github.com/yurivish">
      <img src="https://wsrv.nl/?url=https%3A%2F%2Fgithub.com%2Fyurivish.png&w=128&h=128&fit=cover&mask=circle" width="50" alt="@yurivish">
    </a>
    <a href="https://github.com/jayjoshi64">
      <img src="https://wsrv.nl/?url=https%3A%2F%2Fgithub.com%2Fjayjoshi64.png&w=128&h=128&fit=cover&mask=circle" width="50" alt="@jayjoshi64">
    </a>
    <a href="https://github.com/alangrafu">
      <img src="https://wsrv.nl/?url=https%3A%2F%2Fgithub.com%2Falangrafu.png&w=128&h=128&fit=cover&mask=circle" width="50" alt="@alangrafu">
    </a>
  </p>

  <br/><br/>

  <a href="https://github.com/sponsors/dagucloud">
    <img src="https://img.shields.io/static/v1?label=Sponsor&message=%E2%9D%A4&logo=GitHub&color=%23fe8e86" width="150" alt="Sponsor">
  </a>
</div>

## 贡献

欢迎各种形式的贡献。详情见[贡献指南](CONTRIBUTING.md)。

<a href="https://github.com/dagucloud/dagu/graphs/contributors">
  <img src="https://contrib.rocks/image?repo=dagucloud/dagu" />
</a>

## 许可证

GNU GPLv3：见 [LICENSE](../../LICENSE)。内嵌 API 与商业嵌入的说明见 [LICENSING.md](../../LICENSING.md)。
