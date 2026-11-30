# 工作流（Workflow）页面演示

这些演示工作流展示了 Web UI 中工作流页面的特性：画布、步骤输出、选中步骤的运行、重复、调度、分组和 webhook。参见 [Web UI 文档](https://docs.dagu.sh/overview/web-ui#try-the-demo-workflows)。

## 准备

将工作流复制到一个新目录，并在该目录上启动 Dagu：

```sh
./setup.sh ~/dagu-demo
DAGU_HOME=~/dagu-demo dagu start-all
```

然后打开 `http://localhost:8080`。

请使用新目录，不要使用你正在使用的 Dagu 的 `DAGU_HOME`。`setup.sh` 会覆盖同名文件，再次运行会覆盖这些副本。构建类工作流在 `dags` 目录旁的 `demo-build` 中工作，即 `<data-dir>/demo-build`。

## 工作流

| 工作流 | 展示内容 |
| --- | --- |
| `graph-etl` | 将输出传递给后续步骤的图步骤。 |
| `graph-router` | 路由步骤和生命周期处理器。 |
| `reuse-costly` | 复用先前的输出：运行一次，修改 `middle`，然后单独运行最后一步。 |
| `chain-report` | 按顺序执行的链式步骤。 |
| `chain-backup` | 两个调度：列表显示最近的一次以及 +1 徽标。 |
| `always-running` | 每十秒重复一次且无次数上限的步骤。需手动停止该次运行。 |
| `repeat-until` | 重复执行直到检查通过、最多六次的步骤。 |
| `build-site`、`build-docs` | 跳过输入未变化步骤的构建类工作流。 |
| `webhook-intake` | Webhook 启动器，以及读取 webhook 载荷的运行。 |
| `cleanup-logs`、`disk-check`、`rotate-backups`、`daily-report`、`kpi-export`、`weekly-digest` | `maintenance` 和 `reports` 分组以及调度列。它们的步骤只打印工作流名称。 |

## 调度

调度器加载后，这些工作流会按其调度运行：

- `chain-backup`：每五分钟一次，以及每天 03:30 一次。
- `disk-check`：每 30 分钟一次。
- `cleanup-logs`：每天 02:30 一次。
- `daily-report`：每天 07:00 一次。
- `rotate-backups`：每周日 03:00 一次。
- `weekly-digest`：每周一 09:00 一次。

## Webhook

要启动 `webhook-intake`，请在 Webhook 标签页中创建它的 webhook，并发送 `{"payload": {"order_id": "A-1001"}}`。`record` 步骤会打印 `recorded order A-1001`。
