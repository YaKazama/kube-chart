---
updated_at: "2026-12-20T08:18:10Z"
---

# Gateway API BackendTLSPolicy 模板规格

## Purpose

为 `gateway.networking.k8s.io/v1` 的 `BackendTLSPolicy` 提供 Helm library Chart 渲染能力，使调用方能够以原生对象或抽象字符串配置策略，并输出符合 Gateway API v1.7 的资源。

## ADDED Requirements

### Requirement: BackendTLSPolicy 资源入口与字段提级

系统 MUST 渲染 `apiVersion` 固定为 `gateway.networking.k8s.io/v1`、`kind` 固定为 `BackendTLSPolicy` 的顶层资源，并在与 `metadata` 同层接受 `BackendTLSPolicySpec` 的 `targetRefs`、`validation` 与 `options` 字段后输出为 `spec`。系统 MUST NOT 要求输入提供 `spec` 外层键，MUST NOT 渲染 `status`。

#### Scenario: 最小资源渲染

- **WHEN** 调用方提供平铺的 `name`、`targetRefs` 与 `validation` 输入且不包含 `spec` 外层键
- **THEN** 渲染结果包含固定 `apiVersion`、`kind`、`metadata` 与 `spec`，`spec` 下包含 `targetRefs` 与 `validation`，且不包含 `status`

#### Scenario: 必填内容缺失

- **WHEN** `targetRefs`、`validation` 或 metadata 所需名称缺失、为空或类型非法
- **THEN** 渲染中断并报告对应字段错误

### Requirement: targetRefs 原生对象与抽象字符串

系统 MUST 接受 `targetRefs` 数组元素为 LocalPolicyTargetReferenceWithSectionName 原生对象或抽象字符串 `<name>[#sectionName]/<kind>/<group>`，MUST 支持同一数组混写两种形式，并 MUST 使等价输入渲染结果一致。抽象字符串的 `kind` 与 `group` 段必填，核心 API 组以尾随空段表示，例如 `backend/Service/`。`group` 必填且允许空字符串或 DNS 子域名，`kind` 必填，`name` 必填且为 1～253 字符，`sectionName` 可选且非空时为 1～253 字符的 DNS 子域名。数组 MUST 丢弃 `null`、空对象与仅空白字符串项并去重，清洗后元素数量 MUST 为 1～16，否则中断。

#### Scenario: 原生、抽象与混写结果一致

- **WHEN** `targetRefs` 分别以原生对象、等价抽象字符串及两者混写方式提供
- **THEN** 三种输入渲染出相同的 `targetRefs` 字段内容

#### Scenario: 核心组与分区名抽象写法

- **WHEN** `targetRefs` 包含 `backend/Service/` 与 `backend#https/Service/` 形式的抽象字符串
- **THEN** 渲染结果分别输出空字符串 `group` 以及带 `sectionName` 的目标引用

#### Scenario: 去空、去重与数量校验

- **WHEN** `targetRefs` 包含重复项、空白字符串或 `null` 项，或清洗后数量不在 1～16 范围内
- **THEN** 重复与空项按去空去重处理；数量不在 1～16 范围内时渲染中断

#### Scenario: 非法引用中断

- **WHEN** `targetRefs` 元素类型非法、抽象字符串格式不匹配或字段取值不符合规格
- **THEN** 渲染中断并报告对应元素与字段路径

### Requirement: targetRefs 同一目标选择冲突

系统 MUST 将规范化后 `group`、`kind`、`name` 相同的 `targetRefs` 视为同一 target。同一 target 混用省略 `sectionName` 的整资源选择与带 `sectionName` 的分区选择时 MUST 中断渲染；相同选择 MUST 去重；同一 target 的不同 `sectionName` MUST 允许并存。

#### Scenario: 整资源与分区选择混用

- **WHEN** 两个 `targetRefs` 指向同一 `group`、`kind`、`name`，其中一个省略 `sectionName`，另一个指定 `sectionName`
- **THEN** 渲染中断并报告同一 target 的选择冲突

#### Scenario: 同目标不同分区并存

- **WHEN** 两个 `targetRefs` 指向同一 `group`、`kind`、`name` 且指定不同 `sectionName`
- **THEN** 渲染保留两个 `targetRefs` 条目

### Requirement: validation 输入形式与互斥必填

系统 MUST 接受 `validation` 为原生 BackendTLSPolicyValidation 对象或以下任一种抽象字符串，并 MUST 使等价输入渲染结果一致：

- `<hostname>[@wellKnownCACertificates][ subject (<type>:<hostname|uri>, ...)]`
- `<hostname>@(<group>/<kind>/<name>, ...)[ subject (<type>:<hostname|uri>, ...)]`

`hostname` MUST 为必填的 PreciseHostname，最长 253 字符。`wellKnownCACertificates` MUST 只接受 `System`，输入不区分大小写并归一化为 `System`；抽象字符串中的 `@wellKnownCACertificates` 映射到 `wellKnownCACertificates`，`@(...)` 映射到 `caCertificateRefs`。`wellKnownCACertificates` 与 `caCertificateRefs` MUST 互斥且恰有一个生效：清洗后两者均未提供或同时提供时 MUST 中断渲染。`subject` 为固定界定词，前后以空白分隔，`subject (...)` 映射到 `subjectAltNames`。

#### Scenario: 三种输入形式一致

- **WHEN** `validation` 分别以原生对象、`<hostname>@System` 形式及 `<hostname>@(<group>/<kind>/<name>, ...)` 形式提供等价配置
- **THEN** 三种输入渲染出相同的 `validation` 字段内容

#### Scenario: 互斥必填校验

- **WHEN** `wellKnownCACertificates` 与 `caCertificateRefs` 同时提供，或两者均未提供，包括抽象字符串缺少 `@` 部分
- **THEN** 渲染中断并报告两者必须且只能提供一个

#### Scenario: 固定主机名与枚举校验

- **WHEN** `hostname` 缺失或不符合 PreciseHostname，或 `wellKnownCACertificates` 取值不是 `System`
- **THEN** 渲染中断并报告对应字段错误

#### Scenario: 非法抽象字符串

- **WHEN** `validation` 抽象字符串不符合两种格式之一，或包含非法 `subject` 界定结构
- **THEN** 渲染中断并报告 `validation` 格式错误

### Requirement: caCertificateRefs 与 LocalObjectReference 简写

系统 MUST 接受 `caCertificateRefs` 为 LocalObjectReference 原生对象数组，并 MUST 接受 `validation` 抽象字符串 `@(...)` 中以逗号分隔的 `<group>/<kind>/<name>` 列表项并将其归一化为 LocalObjectReference 对象。`group` 必填且允许空字符串或 DNS 子域名，核心 API 组使用空首段，例如 `/ConfigMap/ca`；`kind` 必填；`name` 必填且为 1～253 字符。数组 MUST 丢弃空项并去重，MUST 省略空结果，非空时元素数量 MUST 不超过 8，超过上限或字段非法时 MUST 中断渲染。

#### Scenario: 原生与抽象引用一致

- **WHEN** `caCertificateRefs` 分别以原生对象数组与 `@(<group>/<kind>/<name>, ...)` 形式提供等价配置
- **THEN** 两种输入渲染出相同的 `caCertificateRefs` 字段内容

#### Scenario: 核心 API 组引用

- **WHEN** 抽象引用列表包含 `/ConfigMap/ca`
- **THEN** 渲染结果输出 `group` 为空字符串、`kind` 为 `ConfigMap`、`name` 为 `ca` 的 LocalObjectReference

#### Scenario: 数量与格式校验

- **WHEN** 引用项字段缺失、格式非法，或去空去重后超过 8 项
- **THEN** 渲染中断并报告对应引用或数量错误

### Requirement: SubjectAltName 条件字段与 subject 映射

系统 MUST 支持 SubjectAltName 对象，`type` 必填且只接受 `Hostname` 与 `URI`，输入不区分大小写并归一化为官方值。当 `type` 为 `Hostname` 时，`hostname` 必填并 MUST 符合 Hostname 格式且最长 253 字符，`uri` 忽略且不输出；当 `type` 为 `URI` 时，`uri` 必填并 MUST 符合 AbsoluteURI 格式且最长 253 字符，`hostname` 忽略且不输出。`validation` 抽象字符串的 `subject (...)` 列表中每个 `<type>:<hostname|uri>` 项 MUST 归一化为一个 SubjectAltName 对象；列表项以逗号分隔，类型与值以首个冒号分隔。`subjectAltNames` 数组 MUST 丢弃空项并去重，MUST 省略空结果，非空时元素数量 MUST 不超过 5，超过上限、必填字段缺失或取值非法时 MUST 中断渲染。

#### Scenario: 按类型渲染条件字段

- **WHEN** SubjectAltName 的 `type` 为 `Hostname` 或 `URI` 并分别提供对应的 `hostname` 或 `uri`
- **THEN** 渲染结果包含 `type` 及对应字段，且不输出另一类型字段

#### Scenario: 条件必填与取值校验

- **WHEN** `type` 缺少对应必填字段，或 `type` 非法、`hostname`/`uri` 格式或长度非法
- **THEN** 渲染中断并报告对应字段错误

#### Scenario: subject 抽象列表映射

- **WHEN** `validation` 抽象字符串包含以空白分隔的 `subject (<type>:<hostname|uri>, ...)` 且列表项合法
- **THEN** 渲染结果输出与原生 SubjectAltName 对象数组等价的内容

#### Scenario: subjectAltNames 数量校验

- **WHEN** `subjectAltNames` 去空去重后超过 5 项
- **THEN** 渲染中断并报告数量错误

### Requirement: spec options 渲染

系统 MUST 接受可选的 `options` 为字符串键值对象；空对象、`null` 或未提供时 MUST 省略该字段；属性数量 MUST 不超过 16，超过时中断。键 MUST 为 1～253 字符且符合 Gateway API v1.7 AnnotationKey 约束，值 MUST 为不超过 4096 字符的字符串并允许空字符串；键或值非法时 MUST 中断渲染。

#### Scenario: options 渲染

- **WHEN** `options` 提供合法键值对
- **THEN** 渲染结果的 `spec` 下包含对应 `options` 字段

#### Scenario: options 省略与失败边界

- **WHEN** `options` 为空对象或 `null`，或属性数量超过 16、键不符合 AnnotationKey、值不是字符串或超过 4096 字符
- **THEN** 空值省略 `options`；超过数量上限或非法键值时渲染中断

## 非目标

- 不修改既有 Gateway API 模板的可观察行为。
- 不渲染 `BackendTLSPolicy.status`。
- 不校验被引用资源在集群中的存在性、证书内容或控制器实现支持范围。
- 不支持 `System` 之外的 `wellKnownCACertificates` 实现自定义取值。
- 不实现 `BackendTLSPolicy` 之外的其他 Gateway API 资源。
