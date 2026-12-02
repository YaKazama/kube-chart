---
updated_at: "2026-12-02T13:59:18Z"
---

# batch.cronJobSpec 与 definitions.jobTemplateSpec 规格

## Purpose

为批处理资源层提供 CronJobSpec 与 JobTemplateSpec 字段片段的渲染入口。

## ADDED Requirements

### Requirement: `batch.cronJobSpec` 字段渲染

系统 MUST 提供 `batch.cronJobSpec` 命名模板，以 `.` 为上下文，通过 `base.get` 从当前上下文解析并按官方字段顺序渲染 `concurrencyPolicy`、`failedJobsHistoryLimit`、`jobTemplate`、`schedule`、`startingDeadlineSeconds`、`successfulJobsHistoryLimit`、`suspend`、`timeZone`。

#### Scenario: 字段顺序

- **WHEN** 当前上下文包含全部字段
- **THEN** 输出顺序为 `concurrencyPolicy`、`failedJobsHistoryLimit`、`jobTemplate`、`schedule`、`startingDeadlineSeconds`、`successfulJobsHistoryLimit`、`suspend`、`timeZone`

#### Scenario: 可选字段缺失

- **WHEN** 任一可选字段缺失或为空字符串
- **THEN** 不输出对应字段

#### Scenario: 可选字段显式零值

- **WHEN** `failedJobsHistoryLimit`、`successfulJobsHistoryLimit` 或 `startingDeadlineSeconds` 显式提供 `0`
- **THEN** 输出 `0`

#### Scenario: concurrencyPolicy 归一化

- **WHEN** `concurrencyPolicy` 大小写不敏感地匹配 `Allow`、`Forbid` 或 `Replace`
- **THEN** 输出对应的官方拼写；不匹配时中断渲染

#### Scenario: 可选字段非法

- **WHEN** 历史保留数量为负数或超过 2147483647、`startingDeadlineSeconds` 为负数、数值字段非整数、`suspend` 非原生 boolean，或 `timeZone` 非字符串
- **THEN** 中断渲染

#### Scenario: schedule 时间宏

- **WHEN** `schedule` 为 `@yearly`、`@annually`、`@monthly`、`@weekly`、`@daily`、`@midnight`、`@hourly` 或 `@reboot`
- **THEN** 输出该 `schedule`

#### Scenario: schedule 5 字段格式

- **WHEN** `schedule` 为合法的 5 字段 Linux crontab，包含数字或月份/星期名称、范围、列表与正整数步长
- **THEN** 输出该 `schedule`

#### Scenario: schedule 非法

- **WHEN** `schedule` 缺失、为空或不符合时间宏与 5 字段 Linux crontab 格式
- **THEN** 中断渲染并报错

#### Scenario: jobTemplate 必填

- **WHEN** `definitions.jobTemplateSpec` 返回空输出
- **THEN** 中断渲染

#### Scenario: jobTemplate 委托

- **WHEN** 调用 `jobTemplate`
- **THEN** 以当前上下文 `.` 调用 `definitions.jobTemplateSpec`，并渲染其返回值

### Requirement: `definitions.jobTemplateSpec` 渲染

系统 MUST 提供 `definitions.jobTemplateSpec` 命名模板，以 `.` 为上下文，按 `metadata`、`spec` 顺序渲染 JobTemplateSpec 字段片段。

#### Scenario: metadata 委托

- **WHEN** 渲染 `metadata`
- **THEN** 以 JobTemplateSpec 身份复用 `definitions.objectMeta`
- **AND** 不输出 `name`、`generateName` 与 `namespace`，标签与注解来源遵循 `definitions.objectMeta` 的 JobTemplateSpec 规则
- **AND** 子模板无有效输出时省略 `metadata`

#### Scenario: spec 必填

- **WHEN** `batch.jobSpec` 返回空输出
- **THEN** 中断渲染并报错

#### Scenario: spec 委托

- **WHEN** 调用 `batch.jobSpec`
- **THEN** 以同一上下文调用并渲染其返回值

### Requirement: `batch.jobSpec` 调用契约

系统 MUST 以当前上下文调用 `batch.jobSpec` 并期望其返回 JobSpec map；本 change 不提供该模板实现。

#### Scenario: 外部提供实现

- **WHEN** 同名的 `batch.jobSpec` 提供合法 JobSpec map
- **THEN** `definitions.jobTemplateSpec` 将该 map 渲染为 `spec`

## MODIFIED Requirements

### Requirement: `batch.cronJob` 资源渲染

系统 MUST 提供 `batch.cronJob` 命名模板，按 Kubernetes 官方 CronJob API 字段顺序渲染 `apiVersion`、`kind`、`metadata`、`spec`，并将 `spec` 透传当前上下文委托 `batch.cronJobSpec` 渲染。

#### Scenario: 输出字段顺序

- **WHEN** 以包含有效 metadata 字段与必填字段的上下文调用 `batch.cronJob`
- **THEN** 输出依次包含 `apiVersion`、`kind`、`metadata`、`spec`
- **AND** `apiVersion` 为 `batch/v1`、`kind` 为 `CronJob`
- **AND** 输出不包含 `status`

#### Scenario: metadata 委托

- **WHEN** 渲染 `metadata`
- **THEN** 其内容与 `definitions.objectMeta` 在相同上下文下的输出一致

#### Scenario: spec 透传委托

- **WHEN** 调用 `batch.cronJob`
- **THEN** 以当前上下文调用 `batch.cronJobSpec`，并在其返回非空时输出 `spec`

#### Scenario: spec 空输出

- **WHEN** `batch.cronJobSpec` 返回空输出
- **THEN** 中断渲染

## 非目标

- 不创建或实现 `batch.jobSpec`。
- 不实现 JobSpec 字段处理。
- 不处理 `status`。
- 不修改 `batch.cronJob` 的 `apiVersion`、`kind` 与 `metadata` 渲染。
