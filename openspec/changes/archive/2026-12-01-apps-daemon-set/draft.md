---
change-id: apps-daemon-set
updated_at: "2026-12-01T09:29:55Z"
---

# apps.DaemonSet 支持

## 目标

- 为 library chart 增加 `apps.DaemonSet` 工作负载能力。

## 需求

- 按 Kubernetes 官方 `apps/v1` DaemonSet 字段定义与顺序渲染 `apiVersion`、`kind`、`metadata` 与 `spec`。
- `spec` 必填。
- 参考 `apps.deployment` 的资源层与 spec 层分工组织该能力。
- 配置结构与 `apps.deployment` 一致：字段直接位于调用上下文，不要求 `apiVersion`、`kind`、`metadata`、`spec` 等原生外层包装。
- 允许复用现有模板：`metadata` 复用 `definitions.objectMeta`，`selector` 复用 `definitions.labelSelector`，`template` 复用 `core.podTemplateSpec`。
- `selector` 行为与 `apps.deployment` 一致：以基础标签补齐 `matchLabels`，保证与 Pod 模板标签一致。
- 本次 change 只处理 DaemonSetSpec 的必填字段 `selector` 与 `template`；不处理孙模板所需字段。
- 禁止渲染 `status`。
- 不处理 values Schema；Schema 在开发完成后单独处理。
- 示例与用户文档不纳入本次 change。

## 期望输入格式

<!-- 只填写用户明确指定的本次特殊限制。 -->

## 约束

- `minReadySeconds`、`revisionHistoryLimit`、`updateStrategy`（含 `rollingUpdate`、`maxSurge`、`maxUnavailable`）暂不处理。
- 不新增 `examples/`、`README.md` 或 `docs/` 内容。

## 非目标

- `apps.DaemonSet` 之外的工作负载或其他 Kubernetes 资源能力。
- DaemonSetSpec 的非必填字段。
- values Schema。
- 示例与用户文档。

## 验收

- 在最小 application Chart 中通过该能力渲染出 `apps/v1` DaemonSet，按顺序包含 `apiVersion`、`kind`、`metadata` 与 `spec`。
- `spec` 包含必填的 `selector` 与 `template`。
- `selector.matchLabels` 覆盖 Pod 模板标签。
- 渲染结果不包含 `status` 与 YAML 文档分隔符。
- `spec`、`selector` 或 `template` 缺失或无效时渲染失败。
- 未处理的 DaemonSetSpec 字段不出现在渲染结果中。
