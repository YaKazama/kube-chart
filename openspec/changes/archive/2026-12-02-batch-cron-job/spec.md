---
updated_at: "2026-12-02T12:46:06Z"
---

# batch.cronJob 与 batch.cronJobSpec 规格

## Purpose

为父 Chart 提供 CronJob 资源字段片段的渲染入口。

## ADDED Requirements

### Requirement: `batch.cronJob` 资源渲染

系统 MUST 提供 `batch.cronJob` 命名模板，按 Kubernetes 官方 CronJob API 字段顺序渲染除 `status` 外的资源字段。

#### Scenario: 输出字段顺序

- **WHEN** 以包含有效 metadata 字段和非空 `spec` 的上下文调用 `batch.cronJob`
- **THEN** 输出依次包含 `apiVersion`、`kind`、`metadata`、`spec`
- **AND** `apiVersion` 为 `batch/v1`、`kind` 为 `CronJob`
- **AND** 输出不包含 `status`

#### Scenario: metadata 委托

- **WHEN** 渲染 `metadata`
- **THEN** 其内容与 `definitions.objectMeta` 在相同上下文下的输出一致

#### Scenario: spec 委托占位子模板

- **WHEN** 上下文中的 `spec` 非空
- **THEN** 以相同上下文调用 `batch.cronJobSpec`，并将 `spec` 渲染为子模板输出
- **AND** 本 change 中子模板为占位实现，`spec` 渲染为 `{}`

#### Scenario: spec 缺失

- **WHEN** 上下文缺少 `spec`，或 `spec` 为空 map
- **THEN** 中断渲染，错误信息指明 `spec` 必填缺失或为空

### Requirement: `batch.cronJobSpec` 占位契约

系统 MUST 提供 `batch.cronJobSpec` 命名模板作为占位实现，接收调用方上下文但不读取、处理或渲染任何 `CronJobSpec` 字段。

#### Scenario: 占位输出

- **WHEN** 以任意上下文调用 `batch.cronJobSpec`
- **THEN** 输出为空且不中断渲染

## 非目标

- 不实现 `batch.cronJobSpec` 的 `CronJobSpec` 字段处理。
- 不输出 `status` 字段。
- 不修改 `definitions.objectMeta` 的行为。
