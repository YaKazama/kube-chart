---
updated_at: "2026-12-04T13:46:30Z"
---

# definitions.podFailurePolicy 与 JobSpec 委托收束规格

## Purpose

为 library Chart 提供 `definitions.podFailurePolicy` 命名模板，把入参 map 渲染为 Kubernetes `batch/v1` 的 `PodFailurePolicy` 字段片段。

## ADDED Requirements

### Requirement: `definitions.podFailurePolicy` 字段渲染

系统 MUST 以入参 map 中的 `rules` 渲染 `PodFailurePolicy` 字段片段，MUST NOT 输出 `rules` 以外的字段。`rules` MUST 必填且只接受 `PodFailurePolicyRule` array；`rules` 缺失、为 `null`、为空数组、不是 array，或元素超过 20 个时 MUST 失败并指出 `rules`。每个元素 MUST 为 map，并以该元素作为上下文委托 `definitions.podFailurePolicyRule`；元素不是 map、子模板返回无效 YAML 或子模板返回空输出时 MUST 失败并指出 `rules[<index>]`。渲染结果 MUST 按输入顺序保留。本模板主动产生的失败消息 MUST 使用 `[definitions.podFailurePolicy]` 前缀，委托公共模板产生的失败 MUST 保留其自身前缀。

#### Scenario: 单个规则

- **WHEN** `rules` 提供 1 个可渲染为 map 的元素
- **THEN** 输出只包含含 1 项的 `rules`

#### Scenario: 多个规则按输入顺序保留

- **WHEN** `rules` 提供 3 个可渲染为 map 的元素
- **THEN** 输出的 `rules` 顺序与输入一致

#### Scenario: 允许 20 个规则

- **WHEN** `rules` 提供 20 个可渲染为 map 的元素
- **THEN** 输出含 20 项 `rules`，渲染不失败

#### Scenario: rules 缺失、为 null 或为空数组

- **WHEN** `rules` 缺失、为 `null` 或为空数组
- **THEN** 渲染失败并指出 `rules`

#### Scenario: rules 不是 array

- **WHEN** `rules` 为 string、number 或 map
- **THEN** 渲染失败并指出 `rules`

#### Scenario: rules 超过 20 个元素

- **WHEN** `rules` 提供 21 个元素
- **THEN** 渲染失败并指出 `rules`

#### Scenario: rules 元素不是 map

- **WHEN** `rules` 的任一元素为 string、number 或 array
- **THEN** 渲染失败并指出对应 `rules[<index>]`

#### Scenario: 子模板返回非法 YAML

- **WHEN** `definitions.podFailurePolicyRule` 返回无法解析为 map 的内容
- **THEN** 渲染失败并指出对应 `rules[<index>]`

#### Scenario: 子模板返回空输出

- **WHEN** `definitions.podFailurePolicyRule` 返回空输出
- **THEN** 渲染失败并指出对应 `rules[<index>]`

## MODIFIED Requirements

### Requirement: `batch.jobSpec` 子模板委托

系统 MUST 将当前上下文 `.` 只读透传给 `core.podTemplateSpec`，并把 `selector`、`podFailurePolicy`、`successPolicy` 字段值经 `fromYaml` 恢复出的原生 map 分别作为上下文委托 `definitions.labelSelector`、`definitions.podFailurePolicy`、`definitions.successPolicy`。字段缺失、为 `null` 与为显式空 map 时 MUST 得到同一结果：省略对应字段且 MUST NOT 失败。字段值无法恢复为 map 时 MUST 失败并指出对应字段。子模板返回无效 YAML 时 MUST 失败并指出对应字段；返回空输出时 MUST 省略对应字段且 MUST NOT 失败；返回 map 时 MUST 渲染于同名字段下。子模板自身失败 MUST 向上传播。本模板主动产生的失败消息 MUST 使用 `[batch.jobSpec]` 前缀，委托公共模板产生的失败 MUST 保留其自身前缀。

#### Scenario: 三个字段按 map 委托

- **WHEN** `selector`、`podFailurePolicy`、`successPolicy` 均提供可恢复为 map 的内容
- **THEN** 三个字段分别输出对应子模板的返回 map

#### Scenario: 字段缺失或为 null

- **WHEN** `selector`、`podFailurePolicy` 或 `successPolicy` 缺失或为 `null`
- **THEN** 对应字段不输出且渲染不失败

#### Scenario: 字段为显式空 map

- **WHEN** `selector`、`podFailurePolicy` 或 `successPolicy` 为显式空 map
- **THEN** 对应字段不输出且渲染不失败

#### Scenario: 字段值不是原生 map

- **WHEN** `selector`、`podFailurePolicy` 或 `successPolicy` 提供 string、number 或 array
- **THEN** 渲染失败并指出对应字段

#### Scenario: 子模板返回空输出

- **WHEN** `selector`、`podFailurePolicy` 或 `successPolicy` 对应的子模板返回空输出
- **THEN** 对应字段不输出且渲染不失败

#### Scenario: 子模板返回非法 YAML

- **WHEN** 任一被委托子模板返回无法解析为 map 的内容
- **THEN** 渲染失败并指出对应字段

## 非目标

- 不创建 `definitions.podFailurePolicyRule`；不实现 `PodFailurePolicyRule` 的 `action`、`onExitCodes`、`onPodConditions` 结构。
- 不改变 `batch.jobSpec` 中 `podFailurePolicy`、`successPolicy`、`selector` 以外的字段行为。
- 不实现 Kubernetes 跨字段组合校验，例如 `podFailurePolicy` 与 `restartPolicy` 的组合约束。
