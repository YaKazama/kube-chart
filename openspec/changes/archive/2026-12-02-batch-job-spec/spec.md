---
updated_at: "2026-12-02T15:44:40Z"
---

# batch.jobSpec 规格

## Purpose

为 library Chart 提供 `batch.jobSpec` 命名模板，把父模板透传的 `.` 渲染为 Kubernetes `batch/v1` Job 的 `spec` 字段片段。

## ADDED Requirements

### Requirement: `batch.jobSpec` 字段渲染

系统 MUST 以父模板透传的 `.` 为上下文，从当前上下文直接读取字段（不要求嵌套 `spec` 键），并按官方 `JobSpec` 字段参考顺序渲染 `activeDeadlineSeconds`、`backoffLimit`、`backoffLimitPerIndex`、`completionMode`、`completions`、`managedBy`、`manualSelector`、`maxFailedIndexes`、`parallelism`、`podFailurePolicy`、`podReplacementPolicy`、`selector`、`successPolicy`、`suspend`、`template`、`ttlSecondsAfterFinished`，只输出已提供的有效字段，不输出 `status`、`apiVersion`、`kind` 或其他父键。

#### Scenario: 最小有效输入

- **WHEN** 上下文仅能渲染出非空 `template`
- **THEN** 输出只包含 `template`

#### Scenario: 全部字段按官方顺序渲染

- **WHEN** 上下文提供全部字段且取值合法
- **THEN** 输出字段顺序与官方 `JobSpec` 参考顺序一致
- **AND** `completionMode` 与 `podReplacementPolicy` 按大小写不敏感输入归一化为官方拼写
- **AND** `selector`、`podFailurePolicy`、`successPolicy` 分别输出对应子模板的渲染结果

#### Scenario: 可选字段缺失或显式零值

- **WHEN** 可选字段缺失
- **THEN** 对应字段不输出
- **WHEN** int32 整数字段显式提供 `0`
- **THEN** 输出 `0`

#### Scenario: 缺少 template

- **WHEN** `core.podTemplateSpec` 返回空输出
- **THEN** 渲染失败并指出 `template` 字段

#### Scenario: 非法枚举

- **WHEN** `completionMode` 不属于 `NonIndexed`、`Indexed`，或 `podReplacementPolicy` 不属于 `Failed`、`TerminatingOrFailed`
- **THEN** 渲染失败并给出合法范围

#### Scenario: 非法数值

- **WHEN** `activeDeadlineSeconds` 不是正整数，或 `backoffLimit`、`backoffLimitPerIndex`、`completions`、`maxFailedIndexes`、`parallelism`、`ttlSecondsAfterFinished` 不是 `0..2147483647` 内的整数
- **THEN** 渲染失败

#### Scenario: 非法 managedBy

- **WHEN** `managedBy` 不符合官方 domain-prefixed path（首个 `/` 前为 RFC 1123 子域，之后为非空 RFC 3986 HTTP 路径字符），或总长度超过 63
- **THEN** 渲染失败

#### Scenario: 非法布尔

- **WHEN** `manualSelector` 或 `suspend` 不是 boolean，也不是 `true`/`false` 字面量
- **THEN** 渲染失败

### Requirement: `batch.jobSpec` 子模板委托

系统 MUST 将当前上下文 `.` 只读透传给 `core.podTemplateSpec`，并将 `selector`、`podFailurePolicy`、`successPolicy` 字段值对应的原生 map 分别作为上下文委托 `definitions.labelSelector`、`definitions.podFailurePolicy`、`definitions.successPolicy`；字段值无法恢复为原生 map 时 MUST 失败并指出对应字段；子模板自身失败 MUST 向上传播。

#### Scenario: 子模板返回非法 YAML

- **WHEN** 任一被委托子模板返回无法解析为 map 的内容
- **THEN** 渲染失败并指出对应字段

#### Scenario: 可选子模板返回空输出

- **WHEN** `selector`、`podFailurePolicy` 或 `successPolicy` 对应的子模板返回空输出
- **THEN** 对应字段不输出

#### Scenario: 可选字段不是原生 map

- **WHEN** `selector`、`podFailurePolicy` 或 `successPolicy` 提供的内容无法解析为 map
- **THEN** 渲染失败并指出对应字段

## 非目标

- 不创建 `definitions.podFailurePolicy`、`definitions.successPolicy`；复用现有 `core.podTemplateSpec` 与 `definitions.labelSelector`。
- 不实现 Kubernetes 跨字段组合校验，例如 `podFailurePolicy` 与 `restartPolicy`、`completionMode` 与 `completions` 的组合约束。
