# Schema v2 迁移指南

## 字段映射

| v1 | v2 |
|----|----|
| `command: echo hello` | `run: echo hello` |
| 多行 `command: |` | `run: |` |
| `script: |` | `run: |` |
| `shell`, `shell_args`, `shell_packages` | 移到 `run:` 步骤的 `with:` 下 |
| `exec:` | `action: exec`，配合 `with.command` 和 `with.args` |
| `type: http` | `action: http.request` |
| `type: ssh` + `command` | `action: ssh.run`，配合 `with.command` |
| `type: postgres` + `command` | `action: postgres.query`，配合 `with.query` |
| `type: sqlite` + `command` | `action: sqlite.query`，配合 `with.query` |
| SQL 导入配置 | `action: postgres.import` 或 `action: sqlite.import` |
| `type: jq` + `command` | `action: jq.filter`，配合 `with.filter` |
| `type: docker` | `action: docker.run` |
| `type: container` | `action: container.run` |
| `type: k8s` 或 `type: kubernetes` | `action: k8s.run` 或 `action: kubernetes.run` |
| `call:` + `params:` | `action: dag.run`，配合 `with.dag` 和 `with.params` |
| 配合 `call:` 的 `parallel:` | 配合 `action: dag.run` 的 `parallel:` |
| `type: router`, `value`, `routes` | `action: router.route`，配合 `with.value` 和 `with.routes` |
| `type: chat`, `messages`, `llm` | `action: chat.completion`，配合 `with.prompt` 或 `with.messages` 以及 LLM 键 |
| `type: harness`，提示词写在 `command` 中 | `action: harness.run`，配合 `with.prompt` |
| `type: template` + `script` | `action: template.render`，配合 `with.template` |
| `type: log` | `action: log.write` |
| `type: mail` | `action: mail.send` |
| `type: archive` | `action: archive.create`、`archive.extract` 或 `archive.list` |
| `type: s3` | `action: s3.upload`、`s3.download`、`s3.list` 或 `s3.delete` |
| `type: sftp` | `action: sftp.upload` 或 `sftp.download` |
| `type: redis` | `action: redis.<operation>` |
| `type: noop` | `action: noop` |
| `step_types:` | `actions:` |
| `config:` | `with:` |

## 本地命令步骤

变更前：

```yaml
steps:
  - id: test
    command: go test ./...
```

变更后：

```yaml
steps:
  - id: test
    run: go test ./...
```

多行 command/script 变更前：

```yaml
steps:
  - id: build
    script: |
      set -e
      npm ci
      npm test
```

变更后：

```yaml
steps:
  - id: build
    run: |
      set -e
      npm ci
      npm test
```

Shell 设置变更前：

```yaml
steps:
  - id: bash
    command: echo "$SHELL"
    shell: bash -e
    shell_args: [-c]
```

变更后：

```yaml
steps:
  - id: bash
    run: echo "$SHELL"
    with:
      shell: bash -e
      shell_args: [-c]
```

`run:` 步骤的 `with:` 中只允许使用 `shell`、`shell_args` 和 `shell_packages`。

## 直接执行

变更前：

```yaml
steps:
  - id: direct
    exec:
      command: /usr/bin/python3
      args: [-u, app.py, --limit, 10]
```

变更后：

```yaml
steps:
  - id: direct
    action: exec
    with:
      command: /usr/bin/python3
      args: [-u, app.py, --limit, 10]
```

## HTTP

变更前：

```yaml
steps:
  - id: request
    type: http
    with:
      method: POST
      url: https://api.example.com/jobs
      body: '{"mode":"daily"}'
```

变更后：

```yaml
steps:
  - id: request
    action: http.request
    with:
      method: POST
      url: https://api.example.com/jobs
      body: '{"mode":"daily"}'
```

## SQL 查询

变更前：

```yaml
steps:
  - id: query
    type: postgres
    command: SELECT * FROM users
    with:
      dsn: ${DATABASE_URL}
```

变更后：

```yaml
steps:
  - id: query
    action: postgres.query
    with:
      dsn: ${DATABASE_URL}
      query: SELECT * FROM users
```

对于 SQLite，请使用 `action: sqlite.query`。

## SSH

变更前：

```yaml
steps:
  - id: deploy
    type: ssh
    command: cd /srv/app && git pull && systemctl restart app
    with:
      host: prod.example.com
      user: deploy
```

变更后：

```yaml
steps:
  - id: deploy
    action: ssh.run
    with:
      host: prod.example.com
      user: deploy
      command: cd /srv/app && git pull && systemctl restart app
```

## 子 DAG

变更前：

```yaml
steps:
  - id: child
    call: workflows/process-account
    params:
      ACCOUNT_ID: acct_123
```

变更后：

```yaml
steps:
  - id: child
    action: dag.run
    with:
      dag: workflows/process-account
      params:
        ACCOUNT_ID: acct_123
```

并行变更前：

```yaml
steps:
  - id: fanout
    call: workflows/process-account
    params:
      ACCOUNT_ID: ${ITEM.account_id}
    parallel:
      items:
        - account_id: acct_1
        - account_id: acct_2
```

并行变更后：

```yaml
steps:
  - id: fanout
    action: dag.run
    with:
      dag: workflows/process-account
      params:
        ACCOUNT_ID: ${ITEM.account_id}
    parallel:
      items:
        - account_id: acct_1
        - account_id: acct_2
```

目前 `parallel:` 要求配合 `action: dag.run` 或 `action: dag.enqueue` 使用。

## Router

变更前：

```yaml
steps:
  - id: route
    type: router
    value: ${STATUS}
    routes:
      success: [deploy]
      failed: [notify]
```

变更后：

```yaml
steps:
  - id: route
    action: router.route
    with:
      value: ${STATUS}
      routes:
        success: [deploy]
        failed: [notify]
```

## jq

变更前：

```yaml
steps:
  - id: pick_name
    type: jq
    command: .name
    script: '{"name":"Alice"}'
```

变更后：

```yaml
steps:
  - id: pick_name
    action: jq.filter
    with:
      filter: .name
      data:
        name: Alice
```

用 `with.input` 指定文件路径。不要同时设置 `with.data` 和 `with.input`。

## Harness

变更前：

```yaml
steps:
  - id: review
    type: harness
    command: Review the current branch and list actionable issues.
    with:
      provider: codex
```

变更后：

```yaml
steps:
  - id: review
    action: harness.run
    with:
      provider: codex
      prompt: Review the current branch and list actionable issues.
```

如果 v1 的 harness 使用 `script:` 传入 stdin，则在 v2 中使用 `with.stdin`。

## Chat

Chat 变更前：

```yaml
steps:
  - id: summarize
    type: chat
    messages:
      - role: user
        content: Summarize ${REPORT_PATH}
    llm:
      provider: openai
      model: gpt-4.1
```

Chat 变更后：

```yaml
steps:
  - id: summarize
    action: chat.completion
    with:
      provider: openai
      model: gpt-4.1
      messages:
        - role: user
          content: Summarize ${REPORT_PATH}
```

## Template

变更前：

```yaml
steps:
  - id: render
    type: template
    with:
      data:
        name: Alice
    script: |
      Hello, {{ .name }}!
```

变更后：

```yaml
steps:
  - id: render
    action: template.render
    with:
      data:
        name: Alice
      template: |
        Hello, {{ .name }}!
```

## 从 `step_types` 到 `actions`

变更前：

```yaml
step_types:
  greet:
    type: command
    description: Print a greeting
    input_schema:
      type: object
      additionalProperties: false
      required: [message]
      properties:
        message:
          type: string
    template:
      command: echo {{ json .input.message }}

steps:
  - id: say_hello
    type: greet
    with:
      message: hello
```

变更后：

```yaml
actions:
  greet:
    description: Print a greeting
    input_schema:
      type: object
      additionalProperties: false
      required: [message]
      properties:
        message:
          type: string
    template:
      run: echo {{ json .input.message }}

steps:
  - id: say_hello
    action: greet
    with:
      message: hello
```

重要差异：

- 不支持 `actions.<name>.type`。
- `actions.<name>.template` 必须恰好包含 `run` 或 `action` 之一。
- 动作模板内部拒绝旧执行字段。
- 自定义动作名称可以包含点号，例如 `slack.notify`。
- 自定义动作名称不能与内置动作名称冲突。

## 应避免的混用语法

不要在 v2 字段旁保留 v1 执行字段：

```yaml
steps:
  - id: bad
    run: echo hello
    command: echo legacy
```

```yaml
steps:
  - id: bad
    action: http.request
    type: http
    with:
      method: GET
      url: https://example.com
```

解析器会拒绝这些写法，因为在同一步骤上 `run:` 和 `action:` 不能与旧执行字段一起使用。
