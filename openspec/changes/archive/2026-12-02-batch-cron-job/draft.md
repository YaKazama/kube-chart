---
change-id: batch-cron-job
updated_at: "2026-12-02T12:43:17Z"
---

# batch.cronJob 与 batch.cronJobSpec 模板

## 目标

- 新增 `batch.cronJob` 命名模板，渲染 CronJob 资源除 `status` 外的全部字段。
- 新增占位子模板 `batch.cronJobSpec`，本 change 不处理其内部字段。

## 需求

- 字段按 Kubernetes 官方 CronJob API 顺序处理：`apiVersion`、`kind`、`metadata`、`spec`；不处理 `status`。
- `metadata` 复用 `definitions.objectMeta` 渲染，不重复实现元数据逻辑。
- `spec` 为必填字段，缺失时中断渲染。
- 子模板 `batch.cronJobSpec` 本次只占位、不处理内部字段。
- 调用 `batch.cronJobSpec` 时以 `.` 透传当前上下文。

## 约束

- 模板名规范为 `batch.cronJob` 与 `batch.cronJobSpec`。
- `batch.cronJobSpec` 只占位，不实现任何 `spec` 字段处理逻辑。

## 非目标

- 不实现 `batch.cronJobSpec` 的字段渲染逻辑。
- 不处理 `status` 字段。
- 不修改 `definitions.objectMeta`。

## 验收

- 可通过 `include "batch.cronJob"` 调用该模板。
- 输出包含 `apiVersion`、`kind`、`metadata`、`spec`，顺序与官方字段顺序一致，且不输出 `status`。
- `metadata` 输出与相同上下文下 `definitions.objectMeta` 的输出一致。
- `spec` 缺失时中断渲染。
- `batch.cronJobSpec` 被调用且接收到与 `batch.cronJob` 相同的上下文。

## 开放问题

- 无。
