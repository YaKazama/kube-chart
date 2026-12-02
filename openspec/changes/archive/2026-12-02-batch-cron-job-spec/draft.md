---
change-id: batch-cron-job-spec
updated_at: "2026-12-02T13:59:18Z"
---

# batch.cronJobSpec 模板

## 目标

- 实现 `batch.cronJobSpec` 命名模板，渲染 CronJobSpec 字段片段。
- 新增 `definitions.jobTemplateSpec`，并让 `batch.cronJob` 透传上下文委托 `batch.cronJobSpec`。

## 需求

- `batch.cronJobSpec` 以 `.` 为上下文，通过 `base.get` 从当前上下文解析字段，不要求嵌套 `spec` 键。
- 按官方顺序处理 CronJobSpec 全部字段：`concurrencyPolicy`、`failedJobsHistoryLimit`、`jobTemplate`、`schedule`、`startingDeadlineSeconds`、`successfulJobsHistoryLimit`、`suspend`、`timeZone`。
- `schedule` 必填，接受 `@yearly`、`@annually`、`@monthly`、`@weekly`、`@daily`、`@midnight`、`@hourly`、`@reboot`，或 5 字段标准 Linux crontab 格式（月份/星期名称支持范围、列表与正整数步长）；通过正则校验，校验失败时中断报错。
- `jobTemplate` 必填由 `definitions.jobTemplateSpec` 返回非空保证；以 `.` 透传委托 `definitions.jobTemplateSpec`。
- `definitions.jobTemplateSpec` 以 `.` 为上下文；设置 `_kind` 后，`metadata` 复用 `definitions.objectMeta`，`spec` 委托 `batch.jobSpec`。
- `batch.jobSpec` 在本 change 只占位、不创建。
- `batch.cronJob` 的 `spec` 改为透传当前上下文委托 `batch.cronJobSpec`；子模板返回空输出时中断。
- 其他字段可选；必填字段缺失或任一字段非法时中断报错。

## 约束

- 本 change 新增 `definitions.jobTemplateSpec`，修改 `batch.cronJob`、`batch.cronJobSpec` 与 `base.env` 正则常量。
- 不创建 `batch.jobSpec`。
- 验证时以同名 fixture 假设 `batch.jobSpec` 返回正确的 map 结构，该结果只证明调用方行为。

## 非目标

- 不创建 `batch.jobSpec`。
- 不实现 JobSpec 字段处理。
- 不修改 `batch.cronJob` 的 `apiVersion`、`kind` 与 `metadata` 渲染。

## 验收

- `include "batch.cronJob" .` 透传上下文，`batch.cronJobSpec` 返回非空时输出 `spec`，空输出时中断。
- `include "batch.cronJobSpec" .` 按官方顺序输出从当前上下文解析的 CronJobSpec 字段。
- `schedule` 为任一合法时间宏（含 `@reboot`）或合法 5 字段 Linux crontab 时通过，缺失或非法时中断。
- `definitions.jobTemplateSpec` 返回空输出时中断；以 `.` 透传委托。
- `definitions.jobTemplateSpec` 输出 `metadata` 与必填 `spec`，且 `metadata` 与 `definitions.objectMeta` 输出一致。
- 可选字段缺失时不输出，已提供但非法时中断。
- 以返回 map 的 `batch.jobSpec` fixture 验证时，`definitions.jobTemplateSpec` 的 `spec` 调用成立。

## 开放问题

- 无。
