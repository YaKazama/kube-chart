---
updated_at: "2026-12-06T15:01:31Z"
---

# core.endpoints 规格

## Purpose

为 library Chart 提供 `v1/Endpoints` 渲染能力：从顶层上下文读取 metadata 与 subsets，支持原生结构与地址、端口字符串简写，并对非法输入中断渲染。

## ADDED Requirements

### Requirement: Endpoints 资源渲染

系统 MUST 渲染单个 `v1/Endpoints`，`apiVersion` 固定为 `v1`，`kind` 固定为 `Endpoints`；`metadata` 使用顶层上下文 `.`（包括 `.Values`、`.Values.global`、`.Context` 以及 labels、annotations）委托 `definitions.objectMeta` 生成，`subsets` 从顶层上下文 `.` 读取。

#### Scenario: 最小输入

- **WHEN** 上下文只提供合法 metadata
- **THEN** 输出包含 `apiVersion: "v1"`、`kind: "Endpoints"` 与 `metadata`，不输出 `subsets`

#### Scenario: 原生 subsets

- **WHEN** `subsets` 为包含 `addresses`、`notReadyAddresses`、`ports` 原生数组的 subset 数组
- **THEN** 每个 subset 输出对应字段，字段键决定 ready 与 not-ready 归属

#### Scenario: subsets 缺失或为空

- **WHEN** `subsets` 缺失、为 null 或为空数组
- **THEN** 输出不包含 `subsets`

#### Scenario: subsets 非数组或元素非对象

- **WHEN** `subsets` 不是数组，或数组元素不是对象
- **THEN** 系统中断渲染

### Requirement: 抽象字符串与原生结构

系统 MUST 接受 `addresses`、`notReadyAddresses`、`ports` 的原生对象数组，以及 `addresses`/`notReadyAddresses` 的地址字符串、`ports` 的端口字符串；同一数组内允许对象与字符串混排；地址简写中 `<ip>[,hostname][@nodeName]` 内部仅使用 `,` 与 `@`，其余位置使用空格或逗号；字段键决定条目类型，不匹配的简写必须中断渲染。

#### Scenario: 地址字符串

- **WHEN** `addresses` 或 `notReadyAddresses` 包含 `<ip>[,hostname][@nodeName] [target (<name>, <namespace>, <kind>, <apiVersion>, <uid>, <resourceVersion>, <fieldPath>)]` 形式的字符串
- **THEN** 系统按位置解析为 EndpointAddress，并将条目保留在所在字段

#### Scenario: 端口字符串

- **WHEN** `ports` 包含 `<port>[/protocol][#name][@appProtocol]` 形式的字符串
- **THEN** 系统解析为 EndpointPort 并输出对应字段

#### Scenario: 混排

- **WHEN** 同一数组同时包含对象与字符串
- **THEN** 系统逐元素归一化并按输入顺序输出

#### Scenario: 字段与简写不匹配

- **WHEN** `addresses` 或 `notReadyAddresses` 中出现端口简写，或 `ports` 中出现地址简写
- **THEN** 系统中断渲染

#### Scenario: 非数组字段

- **WHEN** `addresses`、`notReadyAddresses` 或 `ports` 不是数组
- **THEN** 系统中断渲染

#### Scenario: 未知分隔符

- **WHEN** 地址或端口简写包含不支持的分隔符
- **THEN** 系统中断渲染

### Requirement: 地址与端口校验

系统 MUST 校验 IP、端口、协议、端口名称与 appProtocol，非法时中断渲染。

#### Scenario: 非法 IP

- **WHEN** IP 不是合法 IPv4/IPv6，或属于 loopback（127.0.0.0/8、::1）、link-local（169.254.0.0/16、fe80::/10）或 link-local multicast（224.0.0.0/24、ff02::/16）
- **THEN** 系统中断渲染

#### Scenario: 端口越界

- **WHEN** 端口不是 1-65535 的整数
- **THEN** 系统中断渲染

#### Scenario: 协议缺省与大小写

- **WHEN** 端口简写省略 protocol，或 protocol 为 `tcp`、`udp`、`sctp` 的任意大小写
- **THEN** 省略时不输出 protocol，由 API 默认 TCP 生效；提供时输出官方拼写 `TCP`、`UDP`、`SCTP`

#### Scenario: 未知协议

- **WHEN** protocol 不是 `TCP`、`UDP` 或 `SCTP`
- **THEN** 系统中断渲染

#### Scenario: 非法端口名称或 appProtocol

- **WHEN** name 不符合 DNS_LABEL，或 appProtocol 不符合 Kubernetes label 语法
- **THEN** 系统中断渲染

### Requirement: targetRef 渲染

系统 MUST 将地址 target 小括号内容与原生 targetRef 统一委托 `definitions.objectReference` 渲染；`target` 为固定限定词，小括号内容全部可选且只有一组，按 `name`、`namespace`、`kind`、`apiVersion`、`uid`、`resourceVersion`、`fieldPath` 的位置捕获，字段间使用空格或逗号，未填写内容为空字符串。

#### Scenario: 完整 target

- **WHEN** 地址字符串包含 `target (...)` 的全部字段
- **THEN** 输出完整 targetRef

#### Scenario: 部分 target

- **WHEN** 地址字符串只填写部分位置，其余位置为空
- **THEN** 只输出非空 targetRef 字段，空字符串字段不输出

#### Scenario: 无 target

- **WHEN** 地址字符串不包含 target 子句
- **THEN** 不输出 targetRef

#### Scenario: 原生 targetRef

- **WHEN** 地址对象包含原生 targetRef map
- **THEN** 系统按 ObjectReference 字段输出，所有字段可选

### Requirement: subsets 去重去空

系统 MUST 在 `core.endpoints` 回收 `definitions.endpointSubset` 回传内容后去重、去空，并保持首次出现顺序。

#### Scenario: 重复 subset

- **WHEN** 多个 subset 内容完全相同
- **THEN** 输出只保留一份

#### Scenario: 空 subset

- **WHEN** subset 不包含任何有效 addresses、notReadyAddresses 或 ports
- **THEN** 输出不包含该 subset

## 非目标

- 不校验 `metadata.name` 与 Service 名称一致；该说明只写入模板注释。
- 不处理 Endpoints 以外的资源类型。
