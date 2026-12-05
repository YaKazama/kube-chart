---
change-id: batch-job
updated_at: "2026-12-05T08:28:53Z"
---

# batch.job

## 目标

- 为 Chart 增加渲染 `batch/v1` `Job` 顶层资源的能力。

## 需求

- `batch.job` 是顶层资源渲染入口，输出 `apiVersion`、`kind`、`metadata`、`spec`。
- 按 Kubernetes API 字段顺序渲染。
- 不渲染 `status` 字段。
- 渲染结果非空：`metadata` 与 `spec` 都不能为空；`apiVersion`、`kind`、`metadata`、`spec` 为必填顶层字段。
- JobSpec 内可选字段继续遵循 Kubernetes API 可选语义，不因本次非空要求改为全部必填。
- 复用 `definitions.objectMeta` 渲染 `metadata`，复用 `batch.jobSpec` 渲染 `spec`。

## 期望输入格式

- 输入为可写 map 上下文，JobSpec 字段平铺，字段命名遵循 Kubernetes 官方 API。

## 约束

- 子模板所需上下文透传 `.`。
- `metadata` 非空由 `definitions.objectMeta` 保证；`name` 与 `generateName` 均缺失时将中断。
- 资源结构、上下文透传和失败边界参考 `apps.deployment`。

## 非目标

- 本次不改变现有其他资源的渲染行为。

## 验收

- 渲染结果按 API 顺序只包含非空的 `metadata`、`spec`，不包含 `status`。
- 缺少 `metadata` 或 `spec` 所需内容时不产生可用的渲染结果。

## 开放问题

- 无阻塞开放问题。
