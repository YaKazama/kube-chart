---
updated_at: "2026-11-29T09:07:44Z"
---

# definitions.affinity 原生输入兼容规格

## Purpose

为 Kubernetes `Affinity` 提供统一渲染入口，兼容原生 API map 与既有的短键、元素级抽象写法。

## ADDED Requirements

### Requirement: 原生 Affinity map 输入

`definitions.affinity` MUST 接受标准 Kubernetes `Affinity` map，并按官方长键渲染 `nodeAffinity`、`podAffinity`、`podAntiAffinity`。

#### Scenario: 原生 nodeAffinity

- **WHEN** `nodeAffinity.requiredDuringSchedulingIgnoredDuringExecution` 为包含 `nodeSelectorTerms` 的 map，且 `preferredDuringSchedulingIgnoredDuringExecution` 元素包含 `weight` 与 `preference`
- **THEN** 渲染成功，输出对应的 `nodeSelectorTerms` 与 `weight`、`preference`，内容与输入语义一致

#### Scenario: 原生 podAffinity 与 podAntiAffinity

- **WHEN** `preferredDuringSchedulingIgnoredDuringExecution` 元素包含 `weight` 与 `podAffinityTerm`，`requiredDuringSchedulingIgnoredDuringExecution` 元素为 `PodAffinityTerm` map
- **THEN** 两个子结构均渲染成功，输出与输入语义一致

### Requirement: 抽象兼容输入

`definitions.affinity` MUST 继续接受 `preferred`、`required` 短键与元素级匹配、术语字段，并归一化为原生结构后输出。

#### Scenario: 短键与元素级 nodeAffinity

- **WHEN** `nodeAffinity.required` 为 `NodeSelectorTerm` array，或 preferred 元素在元素级提供 `matchExpressions`、`matchFields`
- **THEN** 输出 `requiredDuringSchedulingIgnoredDuringExecution.nodeSelectorTerms` 与 `preferredDuringSchedulingIgnoredDuringExecution[].preference`

#### Scenario: 元素级 pod 术语

- **WHEN** `podAffinity` 或 `podAntiAffinity` 的 preferred 元素在元素级提供 `weight` 与 `PodAffinityTerm` 字段
- **THEN** 输出 `weight` 与 `podAffinityTerm`

### Requirement: 冲突输入中断

系统 MUST 在同一子结构内短键与对应长键同时存在非空取值，或术语级原生容器键与抽象同级字段同时存在非空取值时中断渲染，不得静默选择或合并。

#### Scenario: 短键与长键并存

- **WHEN** 任一子结构同时提供 `preferred` 与 `preferredDuringSchedulingIgnoredDuringExecution`，或同时提供 `required` 与 `requiredDuringSchedulingIgnoredDuringExecution`
- **THEN** 渲染中断并报告冲突的短键与长键

#### Scenario: nodeAffinity 术语级冲突

- **WHEN** preferred 元素同时提供 `preference` 与元素级 `matchExpressions` 或 `matchFields`
- **THEN** 渲染中断并报告冲突字段

#### Scenario: pod 术语级冲突

- **WHEN** `podAffinity` 或 `podAntiAffinity` 的 preferred 元素同时提供 `podAffinityTerm` 与元素级术语字段
- **THEN** 渲染中断并报告冲突字段

### Requirement: 逐级职责与失败归属

`definitions.affinity` MUST 只解析并委托三个子结构；调度键和术语结构的校验 MUST 由拥有该字段的子结构模板负责，失败消息必须指出所属模板与字段路径。

#### Scenario: 子结构内部非法

- **WHEN** `preferred` 或 pod 子结构的 `required` 取值不是 array，`nodeAffinity.required` 取值既不是 map 也不是 array，或 preferred 的 `preference`、`podAffinityTerm` 不是 map
- **THEN** 由拥有该字段的子结构模板或术语模板中断，错误前缀为其模板名并包含字段路径

### Requirement: 类型与空值边界

系统 MUST 在子结构不是 map 时中断；三个子结构均无有效内容时 MUST 不输出空 map。

#### Scenario: 子结构类型非法

- **WHEN** `nodeAffinity`、`podAffinity` 或 `podAntiAffinity` 的取值不是 map
- **THEN** `definitions.affinity` 中断并报告字段类型

#### Scenario: 全部为空

- **WHEN** 三个子结构均缺失或为空
- **THEN** 不输出任何 affinity 子键，`definitions.affinity` 返回空内容

## 非目标

- 不改变 `definitions.nodeSelector`、`definitions.preferredSchedulingTerm`、`definitions.podAffinityTerm`、`definitions.weightedPodAffinityTerm` 的内部字段行为。
- 不新增 `Affinity` 之外字段或其他 API 版本。
- 不改变 `core.podSpec` 对 affinity 的取值、同级字段合并与输出位置。
- 不改变既有同级 `<字段>Alias` 的识别范围与优先级。
