---
updated_at: "2026-12-14T10:34:13Z"
---

# policy.podDisruptionBudget 规格

## Purpose

为父 Chart 提供渲染单个 `policy/v1` PodDisruptionBudget 的命名模板，按官方字段顺序输出期望态，不输出 `status`。

## ADDED Requirements

### Requirement: PodDisruptionBudget 资源身份与 metadata

系统 MUST 渲染固定 `apiVersion: "policy/v1"` 与 `kind: "PodDisruptionBudget"`，其后按官方字段顺序渲染 `metadata` 与 `spec`，`spec` 内字段 MUST 按 `maxUnavailable`、`minAvailable`、`selector`、`unhealthyPodEvictionPolicy` 顺序输出；`metadata` MUST 委托 `definitions.objectMeta` 渲染，非法元数据按该模板契约中断；名称缺失时渲染 MUST 中断，失败信息 MUST 包含 `name`；系统 MUST NOT 输出 `status`、文档分隔符或 Helm Hooks。

#### Scenario: 最小有效输入

- **WHEN** 调用方提供 `name` 与 `maxUnavailable: 1`
- **THEN** 输出依次包含 `apiVersion`、`kind`、`metadata`、`spec`，`spec` 内只含 `maxUnavailable`

#### Scenario: name 缺失

- **WHEN** 上下文未提供 `name`，包括仅提供 `generateName`
- **THEN** 渲染中断，失败信息包含 `name`

### Requirement: 预算字段互斥与 IntOrString 归一化

系统 MUST 要求 `minAvailable` 与 `maxUnavailable` 恰好设置一个：两者皆缺失（含 `null` 或空字符串）时中断；两者同时设置时中断。
`minAvailable` 与 `maxUnavailable` MUST 接受非负整数、无小数的数值、纯整数字符串与 `0%`–`100%` 百分比；负数、超过 `100%` 的百分比、小数与其他形态 MUST 中断。
归一化后数字 MUST 以 integer 输出，百分比 MUST 以带 `%` 的字符串输出，且 MUST NOT 改写数值或补写默认值。

#### Scenario: 两者皆缺失

- **WHEN** 上下文只提供 `name` 与 `selector`
- **THEN** 渲染中断，失败信息以 `[policy.podDisruptionBudgetSpec]` 开头并同时提及 `maxUnavailable` 与 `minAvailable`

#### Scenario: 两者同时设置

- **WHEN** 同时提供 `maxUnavailable: 1` 与 `minAvailable: "50%"`
- **THEN** 渲染中断，失败信息指明两者互斥

#### Scenario: 合法边界取值

- **WHEN** `maxUnavailable` 依次取 `0`、`"0"`、`3`、`"100%"`
- **THEN** 每次渲染成功，并分别输出 `0`、`0`、`3`、`100%`

#### Scenario: 非法取值

- **WHEN** 预算字段取 `-1`、`150%`、`1.5` 或 `abc`
- **THEN** 渲染中断，失败信息指明允许的取值形态

### Requirement: selector 的缺失与空选择器语义

系统 MUST 在 `selector` 缺失、为 `null` 或为空字符串时省略该字段；MUST 在调用方上下文直接提供显式空对象时输出 `selector` 字段且内容为空 map，表示选择命名空间内全部 Pod；MUST 在 `selector` 为非空对象时委托 `definitions.labelSelector` 渲染，非法内容按该模板契约中断；MUST 在 `selector` 不是对象时中断。

#### Scenario: 缺失

- **WHEN** 上下文不含 `selector`
- **THEN** 输出中不出现 `selector`

#### Scenario: 显式空对象

- **WHEN** 调用方直接在上下文提供 `selector: {}`
- **THEN** 输出包含 `selector` 字段，且其内容为空 map

#### Scenario: 空对象仅来自 Values

- **WHEN** 上下文未直接提供 `selector`，仅 `.Values` 中为 `{}`
- **THEN** 输出中不出现 `selector`

#### Scenario: 非空对象

- **WHEN** `selector` 为 `{matchLabels: {app: web}}`
- **THEN** 输出包含 `selector.matchLabels.app: web`

#### Scenario: 非对象输入

- **WHEN** `selector` 为字符串或其他非对象标量
- **THEN** 渲染中断，失败信息指明 `selector` 必须为对象

### Requirement: unhealthyPodEvictionPolicy 枚举归一化

系统 MUST 在 `unhealthyPodEvictionPolicy` 缺失、为 `null` 或为空字符串时省略该字段，且 MUST NOT 补写默认值；输入 MUST 大小写不敏感地归一化为 `AlwaysAllow` 或 `IfHealthyBudget` 后输出；其他值 MUST 中断。

#### Scenario: 省略默认值

- **WHEN** 上下文不含 `unhealthyPodEvictionPolicy`
- **THEN** 输出中不出现该字段，`spec` 仍包含已设置的预算字段

#### Scenario: 大小写归一化

- **WHEN** 该字段为 `alwaysallow` 或 `ifhealthybudget`
- **THEN** 分别输出 `AlwaysAllow` 与 `IfHealthyBudget`

#### Scenario: 非法枚举

- **WHEN** 该字段为 `Never`
- **THEN** 渲染中断，失败信息列出允许值

## 非目标

- 不输出 `status`，不提供 `PodDisruptionBudgetStatus` 模板或字段。
- 不提供 `Eviction` 子资源模板。
- 不修改其他资源组的模板。
