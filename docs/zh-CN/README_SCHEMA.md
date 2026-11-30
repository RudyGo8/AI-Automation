# Dagu 工作流 Schema 一览

本文是 Dagu 工作流 YAML Schema 的仓库级概览，旨在帮助访问者了解工作流由哪些部分构成、当前的规范语法是什么，以及在需要完整字段级参考时应当查阅何处。

Dagu 工作流是用 YAML 描述的 DAG。当前 Schema 在执行方式上有一个简单的划分：

- `run:` 用于本地 shell 命令和脚本
- `action:` 用于具名内置动作、自定义动作或带版本的远程动作包
- `actions:` 用于可复用的自定义动作定义

较早的 v1 执行字段（`command:`、`script:`、步骤级 `type:`、`call:` 和 `step_types:`）出于兼容性仍然可以加载，但新工作流应使用下文介绍的语法。

## 最小工作流

```yaml
name: release-check
type: graph

params:
  ENVIRONMENT: staging

steps:
  - id: test
    run: go test ./...

  - id: health
    action: http.request
    with:
      method: GET
      url: https://example.com/health
    depends: [test]

  - id: deploy
    run: ./deploy.sh ${ENVIRONMENT}
    depends: [health]
    retry_policy:
      limit: 3
      interval_sec: 10
```

根级 `type:` 控制工作流的执行方式：

- `graph` 按 `depends:` 运行步骤，并可并行运行相互独立的步骤。
- 省略 `type:` 时，`graph` 是默认值。
- `chain` 按顺序运行步骤。
- `agent` 创建 Agent DAG：`steps:` 成为动作目录，由配置的 LLM 选择下一个要运行的动作，直到 `tasks:` 中的每个条目都完成。它要求提供 `llm:` 和 `tasks:`，并禁止使用 `depends:`。

不要将根级 `type:` 与旧的步骤级 `type:` 混淆。步骤级 `type:` 已弃用；具名执行器请使用 `action:`。

不要使用 `- echo hello` 这类标量步骤简写。该写法已弃用；请改用 `run:` 编写显式的步骤对象。

## 心智模型

一个 Dagu 文件包含三个层次：

| 层次 | Fields | 用途 |
|-------|--------|---------|
| 工作流元数据 | `name`, `description`, `group`, `labels` | 用于标识和组织 DAG。 |
| 工作流运行时 | `schedule`, `params`, `env`, `working_dir`, `shell`, `shell_args`, `queue`, `worker_selector`, `timeout_sec`, `max_active_runs`, `artifacts`, `log_output` | 配置 DAG 运行的时间和位置。 |
| 步骤图 | `steps`, `handler_on`, `defaults`, `actions` | 定义可执行的工作、共享的步骤默认值、生命周期处理器和自定义动作。 |

大多数工作流只需要 `name`、`type`、`params` 和 `steps`。

## 步骤结构

每个步骤都包含通用的工作流控制字段，外加一个执行字段。

```yaml
steps:
  - id: step_id
    run: echo hello
    depends: [previous_step]
    env:
      - LOG_LEVEL: info
    timeout_sec: 300
    retry_policy:
      limit: 2
      interval_sec: 5
    output: RESULT
```

通用步骤字段：

| Field | 说明 |
|-------|---------|
| `id` | 用于依赖关系和输出引用的稳定标识符。建议每个步骤都使用。 |
| `name` | 可选的显示名称。 |
| `description` | 步骤描述。 |
| `depends` | 步骤依赖或依赖列表。 |
| `env` | 步骤环境变量。 |
| `working_dir` | 步骤工作目录。 |
| `timeout_sec` | 步骤超时时间，单位为秒。 |
| `retry_policy` | 该步骤的重试行为。 |
| `repeat_policy` | 重复或轮询行为。 |
| `continue_on` | 在指定的失败、跳过、退出码或输出条件下继续执行。 |
| `preconditions` | 步骤启动前必须满足的条件。条件不满足时会跳过该步骤，但不会使本次运行失败；参见 [Failing on Unmet Conditions](https://docs.dagu.sh/writing-workflows/control-flow#failing-on-unmet-conditions)。 |
| `worker_selector` | 所需的 Worker 标签。键和值支持变量替换（例如 `${VAR}`）；并行子 DAG 步骤可以引用 `${ITEM}`。 |
| `stdin` | 通过管道传入步骤命令标准输入的文件路径。 |
| `stdout`, `stderr`, `log_output` | 步骤日志输出配置。`stdout` 还可用于发布 DAG/动作输出。 |
| `output` | 捕获的 stdout 变量，或结构化的步骤级输出。 |
| `output_schema` | 用于校验 stdout JSON 的 JSON Schema。 |
| `approval` | 步骤执行后的人工审批关卡。 |
| `container` | 本地 `run:` 命令的容器上下文。 |

## 用于本地命令的 `run:`

本地 shell 命令和脚本请使用 `run:`。

```yaml
steps:
  - id: hello
    run: echo hello
```

多行的 `run:` 会作为脚本执行：

```yaml
steps:
  - id: build
    run: |
      set -e
      npm ci
      npm test
```

`run:` 也可以是命令数组：

```yaml
steps:
  - id: build_and_test
    run:
      - go build ./...
      - go test ./...
```

`run:` 步骤的 `with:` 中只接受 shell 相关设置：

```yaml
steps:
  - id: bash_step
    run: echo "$SHELL"
    with:
      shell: bash -e
      shell_args: [-c]
      shell_packages: [curl]
```

重要提示：对象形式的 `run:` 不属于当前 Schema。下面的写法无效：

```yaml
steps:
  - run:
      type: shell
      input: echo hello
```

## 用于具名执行的 `action:`

当步骤不只是本地 shell 命令时，请使用 `action:`。

```yaml
steps:
  - id: create_job
    action: http.request
    with:
      method: POST
      url: https://api.example.com/jobs
      body: '{"queue":"default"}'
```

`action:` 的名称用于选择内置动作、自定义动作或带版本的远程动作包。输入和执行器专属选项放在 `with:` 下。

当前的内置动作：

| Action | 用途 | 关键输入 |
|--------|---------|------------|
| `http.request` | HTTP 调用 | `method`、`url`、headers/body 配置 |
| `ssh.run` | 通过 SSH 执行远程 shell | `command`、SSH 连接配置 |
| `exec` | 不经过 shell 解析的直接进程执行 | `command`、可选的 `args` |
| `docker.run` | Docker 执行器 | 可选的 `command`、Docker 配置 |
| `container.run` | 容器执行器 | 可选的 `command`、容器配置 |
| `k8s.run`, `kubernetes.run` | Kubernetes 作业执行 | 可选的 `command`、Kubernetes 配置 |
| `postgres.query`, `sqlite.query` | SQL 查询 | `query`、数据库配置 |
| `postgres.import`, `sqlite.import` | SQL 导入 | `import`、数据库配置 |
| `clickhouse.query` | 通过 HTTP 执行 ClickHouse 查询 | `url`、`query` 或 `file`，可选的 `params`、`settings` |
| `redis.<operation>` | Redis 操作 | Redis 配置；具体操作由动作后缀决定 |
| `jq.filter` | jq 转换 | `filter`，以及 `data` 或 `input` |
| `js.run` | 沙箱中的 JavaScript | `script`，可选的 `input` 或 `input_file` |
| `dag.run` | 子 DAG 执行 | `dag`，可选的 `params` |
| `dag.enqueue` | 异步将子 DAG 加入队列 | `dag`，可选的 `params`，可选的 `queue` |
| `human.task` | 下游步骤继续前由操作员输入 | `prompt`，可选的扁平标量 `form`，可选的 `artifacts`，可选的 `push_back` |
| `router.route` | 条件路由 | `value`、`routes` |
| `chat.completion` | LLM 对话补全 | `prompt` 或 `messages`、模型配置 |
| `harness.run` | CLI 编码智能体 harness | `prompt`、provider 配置、可选的 `stdin` |
| `browser.extract`, `browser.run` | 本地 Chrome 中的浏览器自动化 | `url`、`instruction` 和 `schema`；或 `do` 操作；`llm` 取自 DAG 或 `with.llm` |
| `computer.extract`, `computer.run` | macOS 和 Windows Worker 上的桌面自动化 | `instruction` 和 `schema`；或 `do` 操作；`llm` 取自 DAG 或 `with.llm` |
| `template.render` | text/template 渲染 | `template` 或 `template_ref` 中恰好一个，可选的数据/配置 |
| `log.write` | 日志消息 | `message` |
| `mail.send` | 发送邮件 | mail 执行器配置 |
| `mail.search` | 通过 IMAP 或 Gmail API 搜索邮件 | `mailbox` 和搜索过滤器 |
| `mail.organize` | 邮件的标记和移动 | `mailbox`、`emails`、`mark` 或 `move` |
| `mcp.call` | 通过 Streamable HTTP 调用远程 MCP 工具 | `url`、`tool`，可选的 `arguments`、`headers`、`include_raw`、`save_binary` |
| `a2a.send`, `a2a.get_task` | 通过 JSON-RPC 和 HTTPS 执行远程 A2A 智能体任务 | `agent_url`、`message` 或 `task_id`，可选的 `headers`、`tenant` |
| `xlsx.read` | 读取工作簿 | `path`，可选的 `password`、`sheet`、`range`、`header`、`columns`、`types`、`where` |
| `xlsx.info`, `xlsx.list_sheets` | 工作簿元数据 | `path`，可选的 `password` |
| `xlsx.write`, `xlsx.append` | 写入工作簿 | `path`、`rows` 或 `input` |
| `xlsx.update_rows` | 更新工作簿行 | `path`、`rows`、`key`，可选的 `set` 和 `missing` |
| `xlsx.validate` | 工作簿校验 | `path`、`required`、`not_blank`、`unique`、`types`、`allowed` 中至少一个；可选的 `on_problem`、`max_problems` |
| `xlsx.write_cells` | 模板填充 | `path`、`cells`，可选的 `merge`、`output`、`sheet` |
| `xlsx.sheet` | 工作表管理 | `path`、`operation`、`sheet`，`copy` 和 `rename` 时需 `to`，可选的 `if_exists`、`missing`、`position` |
| `xlsx.convert` | 工作簿导出 | `path`、`output`，可选的 `format`、`encoding`、`delimiter` |
| `xlsx.extract` | 由模型定位表单式工作表中的字段 | `path`、`instruction`、`schema`，以及通过 `llm` 提供的模型；可选的 `sheet`、`range`、`send_values`、`cache` |
| `archive.create`, `archive.extract`, `archive.list` | 归档操作 | 归档配置 |
| `file.stat`, `file.read`, `file.write`, `file.copy`, `file.move`, `file.delete`, `file.mkdir`, `file.list` | 文件操作 | path/source/destination/content 配置 |
| `git.checkout` | 检出 Git 仓库 | `repository`、`path`，可选的 `ref`、`depth`，认证配置 |
| `wait.duration`, `wait.until`, `wait.file`, `wait.http` | 等待或轮询时间、文件或 HTTP 就绪状态 | `duration`、`until`、`path`、`url`，可选的轮询配置 |
| `s3.upload`, `s3.download`, `s3.list`, `s3.delete` | S3 操作 | S3 配置 |
| `sftp.upload`, `sftp.download` | SFTP 传输 | SFTP 配置 |
| `noop` | 仅输出或仅审批的占位步骤 | 无 `with`，或空的 `with` |
| `owner/repo@version`, `name@version`, `source:target@version` | 远程动作包 | `with:` 下的调用方输入对象 |

在同一个步骤上，`run:` 与 `action:` 互斥。二者中任何一个都不要与旧执行字段组合使用，例如 `command:`、`script:`、步骤级 `type:`、`call:`、`messages:`、`llm:`、`value:` 或 `routes:`。

远程动作包包含一个 `dagu-action.yaml` 清单和一个 DAG 入口。只要执行该动作的进程能够解析 Git ref，诸如 `acme/dagu-action-notify@v1.2.0` 这样的 GitHub ref 和诸如 `slack@v1.2.0` 这样的官方 ref 就可以在不同 Worker 池之间通用。显式的 `source:` ref 支持本地路径、`file://` 路径和 Git URL；本地路径必须存在于执行该动作步骤的 Worker 上。

动作清单的 `inputs` Schema 会在动作 DAG 启动前校验调用方的 `with:` 对象。`outputs` Schema 会在最终动作输出对象以 `${step.outputs.*}` 暴露给父步骤之前，校验由 `stdout.outputs` 或 `action: outputs.write` 发布的该对象。

## 常见动作示例

### 人工任务

`human.task` 用于需要等待操作员输入的独立无进程步骤。它要求显式的 `id` 和 `with.prompt`；对于仅需确认的任务，请省略 `with.form`。添加 `with.artifacts` 可将本次运行的产物展示给操作员作为评审上下文。人工任务只允许出现在根 DAG 中。包含人工任务的根 DAG 可以在本地运行，也可以在由其 DAG 级 `worker_selector` 选定的分布式 Worker 上运行。

```yaml
steps:
  - id: review
    action: human.task
    with:
      prompt: Choose the deployment target
      form:
        type: object
        properties:
          environment:
            type: string
            enum: [staging, production]
          notify:
            type: boolean
            default: true
        required: [environment]

  - id: deploy
    depends: [review]
    run: ./deploy.sh '${steps.review.outputs.environment}'
```

`with.artifacts` 的条目是相对于产物的路径；绝对路径、`~` 和 `..` 片段会被拒绝。与 `prompt` 一样，它们会在任务打开时进行值解析，解析后的路径会按相同规则再次检查。引用产物并不会启用产物存储，产物缺失也绝不会阻止任务完成。

表单的 `additionalProperties` 默认为 `false`。每个声明的表单属性都是一个步骤输出，在提交或取默认值时发布，并可通过 `${steps.<step_id>.outputs.<name>}` 使用；不要在人工任务上编写 `outputs:`。可在本地 CLI 环境中用 `dagu human-task complete --run-id=<run-id> --step=review <dag-name>` 完成等待中的任务；当表单接受输入时，可重复添加 `--input key=value` 标志，或提供一个 `--inputs-json` 对象。要恢复分布式运行，调度器必须处于运行状态。

### SQL 查询

```yaml
steps:
  - id: active_users
    action: postgres.query
    with:
      dsn: ${DATABASE_URL}
      query: SELECT id, email FROM users WHERE active = true
```

内置的 SQL 动作族支持 PostgreSQL 和 SQLite。当工作流需要 DuckDB 同时又要让 Dagu 核心二进制保持无 cgo 时，请使用官方 `duckdb@v1` 远程动作。

```yaml
steps:
  - id: analyze
    action: duckdb@v1
    with:
      query: SELECT 42 AS answer
```

### 子 DAG

当父工作流必须等待子 DAG 的结果时，请使用 `dag.run`：

```yaml
steps:
  - id: process_account
    action: dag.run
    with:
      dag: workflows/process-account
      params:
        ACCOUNT_ID: acct_123
        REGION: us-east-1
```

当父工作流只需创建一个已排队的子 DAG 运行并继续执行时，请使用 `dag.enqueue`：

```yaml
steps:
  - id: queue_account_report
    action: dag.enqueue
    with:
      dag: workflows/account-report
      params:
        ACCOUNT_ID: acct_123
      queue: background
```

`dag.enqueue` 接受与 `dag.run` 相同的 `with.dag` 和 `with.params` 输入，此外还接受 `with.queue` 来覆盖排队子运行的队列。

目前 `parallel:` 要求配合 `action: dag.run` 或 `action: dag.enqueue` 使用：

```yaml
steps:
  - id: fanout
    action: dag.run
    with:
      dag: workflows/process-account
      params:
        ACCOUNT_ID: ${ITEM.account_id}
        REGION: ${ITEM.region}
    parallel:
      max_concurrent: 3
      items:
        - account_id: acct_1
          region: us-east-1
        - account_id: acct_2
          region: eu-west-1
```

### 等待 HTTP 就绪

```yaml
steps:
  - id: wait_for_api
    action: wait.http
    with:
      url: https://api.example.com/health
      status: 200
      poll_interval: 5s
      request_timeout: 10s
    timeout_sec: 300
```

对于 `wait.file` 和 `wait.http` 这类轮询动作，请使用 `timeout_sec` 限制总等待时间。

### Harness

```yaml
harnesses:
  codex-cli:
    binary: codex
    prefix_args: [exec]
    prompt_mode: arg

steps:
  - id: review
    action: harness.run
    with:
      provider: codex-cli
      prompt: Review the current branch and list actionable issues.
```

新工作流建议优先使用 `action: harness.run`。兼容性说明：顶层 `harness:` 配置只为显式的 harness 步骤提供默认值，不会把普通的 `run:`、`exec:` 或 `script:` 步骤变成 harness 步骤。

## 可复用的自定义动作

使用顶层 `actions:` 定义经过校验的可复用动作。

```yaml
actions:
  release.announce:
    description: Print a release announcement
    input_schema:
      type: object
      additionalProperties: false
      required: [channel, version]
      properties:
        channel:
          type: string
          enum: [changelog, slack]
        version:
          type: string
    template:
      run: echo {{ json .input.channel }} {{ json .input.version }}

steps:
  - id: announce
    action: release.announce
    with:
      channel: changelog
      version: v1.2.3
```

自定义动作的规则：

- 动作名称必须匹配
  `^[A-Za-z][A-Za-z0-9_-]*(\.[A-Za-z][A-Za-z0-9_-]*)*$`。
- `input_schema` 为必填，且必须解析为对象 Schema。
- `template` 为必填，且必须恰好包含 `run` 或 `action` 之一。
- `actions:` 定义内部不支持 `type:`。
- 动作模板内部拒绝旧执行字段。
- 调用处的 `with:` 会依据 `input_schema` 进行校验。
- 自定义动作可以调用其他自定义动作；递归引用会被拒绝。

旧的 `step_types:` 仍可加载，但已弃用。新的可复用定义请使用 `actions:`。

## 输出

字符串形式的 `output:` 会将去除首尾空白后的 stdout 捕获为扁平变量：

```yaml
steps:
  - id: version
    run: git rev-parse --short HEAD
    output: VERSION

  - id: publish
    run: echo "Publishing ${VERSION}"
    depends: [version]
```

对象形式的 `output:` 会发布结构化的步骤输出：

```yaml
steps:
  - id: inspect
    run: echo '{"version":"v1.2.3","artifact":{"url":"https://example.test/app.tgz"}}'
    output:
      version:
        from: stdout
        decode: json
        select: .version
      artifact:
        from: stdout
        decode: json
        select: .artifact

  - id: publish
    depends: [inspect]
    run: echo "${inspect.output.version} ${inspect.output.artifact.url}"
```

结构化输出的来源是 `stdout`、`stderr` 和 `file`。解码器为 `text`、`json` 和 `yaml`。`select` 需要配合 `json` 或 `yaml` 使用。

当 DAG 或远程动作需要向调用方返回值时，请使用 `stdout.outputs` 或 `action: outputs.write`：

```yaml
steps:
  - id: notify
    run: ./notify.sh
    stdout:
      outputs:
        fields:
          messageId:
            decode: json
            select: .id

  - id: publish
    action: outputs.write
    with:
      values:
        status: sent
```

调用方可见的输出可通过 `${step.outputs}` 或 `${step.outputs.messageId}` 获取。这与对象形式的 `output:` 不同，后者作用域为单个步骤，仍可通过 `${step.output.*}` 使用。

## 生命周期处理器

使用 `handler_on` 定义生命周期步骤：

```yaml
handler_on:
  failure:
    action: log.write
    with:
      message: Workflow failed
  exit:
    run: ./cleanup.sh

steps:
  - id: main
    run: ./run.sh
```

处理器使用与普通步骤相同的当前步骤执行语法。

## 校验与权威来源

编辑工作流 YAML 时，请使用以下命令：

```sh
dagu validate workflow.yaml
dagu schema dag
dagu schema dag steps
```

实现层面的参考：

- `internal/cmn/schema/dag.schema.json` - 生成的 JSON Schema，供编辑器工具和 Schema 导航使用
- `internal/spec/step_v2.go` - `run:` 和 `action:` 的规范化
- `internal/spec/step_types.go` - 自定义 `actions:` 与旧 `step_types:` 的处理
- `internal/spec/deprecation.go` - 已弃用的 v1 语法警告
- [`SCHEMA_MIGRATION.md`](./SCHEMA_MIGRATION.md) - 从 v1 语法到当前 Schema 的迁移说明
