# batch.job 任务

## 实施

- [x] T1 `templates/api-resources/Batch/_Job.tpl`：仅新增 `batch.job` 命名模板及其契约注释，固定渲染 `batch/v1` 与 `Job`，设置 `_kind`/`_rkind`，以 `.` 透传上下文调用 `definitions.objectMeta` 与 `batch.jobSpec`，校验解析错误与空输出后用 `base.field` 渲染 `metadata` 与 `spec`；对应 `Decision: 顶层资源结构参考 apps.deployment`、`Decision: 委托既有 metadata 与 JobSpec 能力`。

## 验证

- [x] V1 `/tmp/sd-kube-chart/` 最小有效输入：新建最小 application Chart 并加载 `batch.job` 与真实依赖，执行 `helm template` 渲染含 `name` 与含 `name`、`image` 的 `containers` 的 Job；预期顶层顺序为 `apiVersion`、`kind`、`metadata`、`spec`，`spec.template.spec.restartPolicy` 为 `Never`，无 `status`。
- [x] V2 `/tmp/sd-kube-chart/` 较完整有效输入：在同一隔离 Chart 中加入 `namespace`、`labels`、`annotations`、`podAnnotations`、`completions`、`parallelism`、`backoffLimit`、`ttlSecondsAfterFinished`、`suspend` 及输入 `status`，执行 `helm template`；预期扩展字段按 API 顺序渲染且不输出 `status`。
- [x] V3 `/tmp/sd-kube-chart/` 关键失败输入：在同一隔离 Chart 中分别省略 `name` 与 `generateName`、省略 `containers`、提供空 `containers`，执行 `helm template`；预期均失败且不产生部分 Job 输出。
