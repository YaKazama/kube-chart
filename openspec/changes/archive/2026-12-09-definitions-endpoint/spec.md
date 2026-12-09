---
updated_at: "2026-12-09T15:21:23Z"
---

# definitions.endpoint 规格

## Purpose

为 Kubernetes Endpoint 及其 conditions、hints、ForNode、ForZone 结构提供可复用的 YAML 字段片段渲染能力。

## ADDED Requirements

### Requirement: Endpoint 字段片段渲染

系统 MUST 将原生 map 上下文渲染为 Kubernetes Endpoint YAML 字段片段，字段顺序固定为 `addresses`、`conditions`、`deprecatedTopology`、`hints`、`hostname`、`nodeName`、`targetRef`、`zone`，且 MUST NOT 输出父级键。

#### Scenario: 渲染全部字段

- **WHEN** 提供合法的 `addresses`、`conditions`、`deprecatedTopology`、`hints`、`hostname`、`nodeName`、`targetRef`、`zone`
- **THEN** 按固定顺序输出全部字段

#### Scenario: 省略空字段

- **WHEN** 可选字段缺失、`null` 或为空 map/空数组
- **THEN** 不输出对应字段

#### Scenario: addresses 为 string array

- **WHEN** `addresses` 为 string array
- **THEN** 清洗后逐项校验并渲染

#### Scenario: addresses 非法

- **WHEN** `addresses` 缺失、不是 string array、清洗后数量不在 1–100 项或包含非 IPv4/IPv6 值
- **THEN** 渲染中断并报告对应字段错误

#### Scenario: hostname 非法

- **WHEN** `hostname` 不是小写 RFC 1123 DNS Label
- **THEN** 渲染中断

#### Scenario: nodeName 与 zone 不做格式校验

- **WHEN** `nodeName` 或 `zone` 为任意非空字符串
- **THEN** 原样渲染，不执行命名格式校验

#### Scenario: deprecatedTopology 原样渲染

- **WHEN** `deprecatedTopology` 为非空 map
- **THEN** 原样渲染其键值，不做键值校验

#### Scenario: conditions、deprecatedTopology 与 hints 非 map

- **WHEN** `conditions`、`deprecatedTopology` 或 `hints` 不是原生 map
- **THEN** 渲染中断

### Requirement: EndpointConditions 字段片段渲染

系统 MUST 从原生 map 渲染 `ready`、`serving`、`terminating` 三个可选布尔字段，顺序固定为 `ready`、`serving`、`terminating`；显式 `false` MUST 渲染为 `false`，缺失或 `null` MUST 不输出。

#### Scenario: 渲染显式 false

- **WHEN** `ready` 为 `false`
- **THEN** 输出 `ready: false`

#### Scenario: 非法布尔值

- **WHEN** 任一条件字段不是布尔值或小写 `true`/`false` 字符串
- **THEN** 渲染中断

### Requirement: EndpointHints 归一化与委托

系统 MUST 从原生 map 读取可选 `forNodes`、`forZones`，按 `forNodes`、`forZones` 顺序输出；string 元素 MUST 归一化为仅含 `name` 的 map；map 元素 MUST 直接使用；空 `name` MUST 不输出；重复 `name` MUST 按首次出现保留；归一化后超过 8 项 MUST 中断；非 string、非 map 元素 MUST 中断。`forNodes` MUST 逐元素委托 `definitions.forNode`，`forZones` MUST 逐元素委托 `definitions.forZone`。

#### Scenario: string array 归一化

- **WHEN** `forNodes` 或 `forZones` 为 string array
- **THEN** 每个非空字符串归一化为 `name` map 后渲染

#### Scenario: map array 直接委托

- **WHEN** `forNodes` 或 `forZones` 为 map array
- **THEN** 每个 map 直接委托对应子模板，只输出其 `name`

#### Scenario: 丢弃空 name 并去重

- **WHEN** 归一化结果包含空 `name` 或重复 `name`
- **THEN** 丢弃空项，只保留重复 `name` 的首次出现

#### Scenario: 超过 8 项

- **WHEN** 归一化后的 `forNodes` 或 `forZones` 超过 8 项
- **THEN** 渲染中断

#### Scenario: 非法元素

- **WHEN** `forNodes` 或 `forZones` 包含非 string、非 map 元素
- **THEN** 渲染中断

### Requirement: ForNode 与 ForZone 字段片段渲染

系统 MUST 从原生 map 渲染可选 `name`；空 `name` MUST 不输出；非空 `name` MUST 按 Kubernetes Node 命名规则校验为 RFC 1123 子域名；非 string 的 `name` MUST 中断；系统 MUST NOT 执行去重或最多 8 项校验。

#### Scenario: 渲染 name

- **WHEN** 上下文为含非空 `name` 的原生 map
- **THEN** 按 Node 命名规则校验后输出 `name`

#### Scenario: 空 name 省略

- **WHEN** `name` 缺失、`null` 或为空字符串
- **THEN** 不输出 `name`

#### Scenario: 非法 name

- **WHEN** `name` 非空但不符合 RFC 1123 子域名
- **THEN** 渲染中断

#### Scenario: name 非 string

- **WHEN** `name` 不是 string
- **THEN** 渲染中断

### Requirement: targetRef 归一化与委托

系统 MUST 接受 map 或 string 形式的 `targetRef`；string MUST 按 `<name>[,namespace][,kind][,apiVersion][,uid][,resourceVersion][,fieldPath]` 解析为 ObjectReference map；结果 MUST 委托 `definitions.objectReference` 渲染；格式非法 MUST 中断；空 map 或空字符串 MUST 不输出。

#### Scenario: map 形式

- **WHEN** `targetRef` 为非空 map
- **THEN** 委托 `definitions.objectReference` 渲染

#### Scenario: string 形式

- **WHEN** `targetRef` 为符合 `<name>[,namespace][,kind][,apiVersion][,uid][,resourceVersion][,fieldPath]` 的字符串
- **THEN** 解析为 map 后委托 `definitions.objectReference` 渲染

#### Scenario: 非法 string

- **WHEN** `targetRef` 字符串不符合上述格式
- **THEN** 渲染中断

#### Scenario: 空值省略

- **WHEN** `targetRef` 为空 map 或空字符串
- **THEN** 不输出 `targetRef`

## 非目标

- 不修改上述模板之外的其他核心模板。
- 不新增 EndpointSlice 父级字段、values 结构或用户文档。
- 不为 `nodeName`、`zone` 增加命名格式校验。
