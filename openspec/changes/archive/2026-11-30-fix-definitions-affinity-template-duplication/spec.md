---
updated_at: "2026-11-30T08:15:04Z"
---

# 收束 affinity 模板的同构重复规格

## MODIFIED Requirements

### Requirement: affinity 调度输入与输出保持不变

系统 MUST 在收束后保持 `definitions.nodeAffinity`、`definitions.podAffinity`、`definitions.podAntiAffinity`、`definitions.preferredSchedulingTerm`、`definitions.weightedPodAffinityTerm` 的现有输入形态、输出 YAML 语义与失败触发条件不变。

#### Scenario: nodeAffinity 的 preferred 与 required

- **WHEN** `nodeAffinity` 使用 preferred/required 短键或长键，preferred 元素使用原生 `preference` 或元素级 `matchExpressions`、`matchFields`
- **THEN** 输出与收束前一致；短键与长键并存、元素级字段与 `preference` 并存、类型非法或必填缺失时按原条件中断

#### Scenario: podAffinity 与 podAntiAffinity 的 preferred 与 required

- **WHEN** `podAffinity` 或 `podAntiAffinity` 使用 preferred/required 短键或长键，preferred 元素使用原生 `podAffinityTerm` 或元素级术语字段
- **THEN** 输出与收束前一致；短键与长键并存、`podAffinityTerm` 与元素级术语字段并存、类型非法或必填缺失时按原条件中断

#### Scenario: preferredSchedulingTerm 与 weightedPodAffinityTerm

- **WHEN** 两个结构分别提供 `weight` 与 `preference` 或 `weight` 与 `podAffinityTerm`
- **THEN** 成功输出与收束前一致；必填缺失、整数形态非法、权重超出 1-100、术语不是 map 或子模板返回非法 YAML 时按原条件中断

### Requirement: pod 术语数组的失败消息归属

系统 MUST 将 `definitions.podAffinity` 与 `definitions.podAntiAffinity` 的术语数组类型、元素类型、元素归一化与子模板 YAML 失败消息前缀统一为对应的 owner 模板名，并保留字段路径与原因。

#### Scenario: 术语字段不是数组

- **WHEN** preferred 或 required 的取值不是数组
- **THEN** 渲染中断，消息以 `[definitions.podAffinity]` 或 `[definitions.podAntiAffinity]` 开头，并包含字段名

#### Scenario: 数组元素不是 map

- **WHEN** preferred 或 required 的元素不是 map
- **THEN** 渲染中断，消息以对应 owner 模板名开头，并包含字段名与元素下标

#### Scenario: preferred 元素归一化或子模板失败

- **WHEN** preferred 元素同时提供 `podAffinityTerm` 与元素级术语字段，或子模板返回非法 YAML
- **THEN** 渲染中断，消息以对应 owner 模板名开头，并包含字段名、元素下标与原因

## 非目标

- 不改变任何输入字段、短键、同级别名、默认值或输出 YAML。
- 不改变 `definitions.nodeAffinity`、`definitions.preferredSchedulingTerm`、`definitions.weightedPodAffinityTerm` 的失败消息前缀。
- 不处理本 change 之外的其他同构重复项。
