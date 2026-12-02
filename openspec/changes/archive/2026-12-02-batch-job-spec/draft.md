---
change-id: batch-job-spec
updated_at: "2026-12-02T15:41:33Z"
---

# batch.jobSpec 模板

## 目标

- 为 library Chart 增加 `batch.jobSpec` 模板，基于父模板透传的 `.` 渲染 Kubernetes Job 的 `spec`。

## 需求

- 上下文是父模板透传的 `.`；通过 `base.get` 从当前上下文解析字段，不要求嵌套 `spec` 键。
- 字段按本地 [v1.36 API 参考](../../references/kubernetes-api-v1.36.html) 的 `JobSpec v1 batch` 字段表顺序实现和渲染。
- `template` 必填，其他字段可选。
- `template` 向下透传 `.`，复用现有子模板 `core.podTemplateSpec`。
- 字段的枚举值、正则校验规则等按官方定义处理。
- `podFailurePolicy` 对应子模板 `definitions.podFailurePolicy`，委托上下文必须是原生 map。
- `selector` 对应现有子模板 `definitions.labelSelector`，委托上下文是 `selector` 字段的原生 map；抽象简写与原生 map 的归一化由该子模板负责。
- `successPolicy` 对应子模板 `definitions.successPolicy`，委托上下文必须是原生 map。
- `selector`、`podFailurePolicy`、`successPolicy` 解析结果不是 map 时中断并指出对应字段。
- `definitions.podFailurePolicy`、`definitions.successPolicy` 以 `include` 模板名称占位，不创建对应模板；`core.podTemplateSpec` 与 `definitions.labelSelector` 复用现有实现。

## 约束

- `template` 验证时假设 `core.podTemplateSpec` 返回结果是正确的。

## 非目标

- 不创建本次未列出的子模板。
- 不实现 Kubernetes 跨字段组合校验，例如 `podFailurePolicy` 与 `restartPolicy`、`completionMode` 与 `completions` 的组合约束。

## 验收

- 输入符合官方定义时，`helm template` 渲染出按 API 文档顺序排列的 Job `spec`。
- 缺少 `template`（`core.podTemplateSpec` 返回空）时渲染失败。
- 字段值不满足官方枚举、正则或数值范围时渲染失败。
- `manualSelector`、`suspend` 不是 boolean 或 `true`/`false` 字面量时渲染失败。
- `selector`、`podFailurePolicy`、`successPolicy` 不是 map 时渲染失败。
- 可选子模板返回空输出时对应字段省略；返回非法 YAML 时渲染失败。

## 开放问题

- 无。
