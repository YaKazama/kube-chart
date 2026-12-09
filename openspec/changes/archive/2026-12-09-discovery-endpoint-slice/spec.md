---
updated_at: "2026-12-09T13:49:21Z"
---

# discovery.endpointSlice 规格

## Purpose

提供顶层命名模板 `discovery.endpointSlice`，将调用方上下文渲染为 `discovery.k8s.io/v1` EndpointSlice 清单。

## ADDED Requirements

### Requirement: 资源身份与 metadata

`discovery.endpointSlice` MUST 输出固定 `apiVersion: discovery.k8s.io/v1` 与 `kind: EndpointSlice`，并 MUST 按 `apiVersion`、`kind`、`addressType`、`endpoints`、`metadata`、`ports` 的顺序渲染字段。

`metadata` MUST 通过 `definitions.objectMeta` 渲染并透传调用方上下文；`metadata.name` 视为始终存在，本模板不额外校验名称，名称、标签、注解、namespace 等字段的校验由 `definitions.objectMeta` 负责。

#### Scenario: 固定资源身份

- **WHEN** 调用方上下文包含任意 `apiVersion` 或 `kind`
- **THEN** 输出仍为 `apiVersion: discovery.k8s.io/v1` 与 `kind: EndpointSlice`

#### Scenario: 字段顺序

- **WHEN** 调用方上下文包含 `addressType`、`endpoints`、`metadata` 与 `ports`
- **THEN** 输出字段顺序为 `apiVersion`、`kind`、`addressType`、`endpoints`、`metadata`、`ports`

#### Scenario: metadata 委托

- **WHEN** 调用方上下文包含 `name`、`labels` 或 `annotations`
- **THEN** `metadata` 包含 `definitions.objectMeta` 渲染出的对应字段

### Requirement: addressType

`discovery.endpointSlice` MUST 从调用方上下文读取 `addressType`；缺失或为空时 MUST 中断渲染。`addressType` MUST 按 `IPv4`、`IPv6`、`FQDN` 做大小写不敏感校验，并以官方拼写输出；不匹配时 MUST 中断渲染。

#### Scenario: 大小写归一化

- **WHEN** `addressType` 为 `ipv4`、`Ipv6` 或 `fqdn`
- **THEN** 输出分别为 `IPv4`、`IPv6` 或 `FQDN`

#### Scenario: 缺失或非法

- **WHEN** `addressType` 缺失、为空或不在允许集合内
- **THEN** 渲染中断

### Requirement: endpoints

`discovery.endpointSlice` MUST 始终输出 `endpoints` 字段。每个 `endpoints` 元素 MUST 为 map，并作为 `definitions.endpoint` 的上下文；`definitions.endpoint` 返回的 YAML map 作为端点元素。返回空内容的元素 MUST 丢弃，重复的完整对象 MUST 去重。

`endpoints` 缺失或为空时 MUST 输出 `endpoints: []`。去重、去空后的元素数量 MUST 不超过 1000；超过时 MUST 中断渲染。`endpoints` 不是列表或元素不是 map 时 MUST 中断渲染。

#### Scenario: 缺失或空列表

- **WHEN** `endpoints` 缺失或为空列表
- **THEN** 输出包含 `endpoints: []`

#### Scenario: 去重与去空

- **WHEN** 多个元素渲染为相同的完整对象，或某个元素渲染为空
- **THEN** 相同对象只保留一个，空结果不输出

#### Scenario: 数量上限

- **WHEN** 去重、去空后的 `endpoints` 数量为 1001
- **THEN** 渲染中断

#### Scenario: 非法容器或元素类型

- **WHEN** `endpoints` 不是列表或存在非 map 元素
- **THEN** 渲染中断

### Requirement: ports

`discovery.endpointSlice` MUST 复用 `old.endpointPort` 渲染每个 `ports` 元素。`ports` 不是列表时 MUST 中断渲染；每个 `ports` 元素 MUST 为 map 或 string；string MUST 按 `<port>[/protocol][#name][@appProtocol]` 语法解析为 EndpointPort map。解析或 `old.endpointPort` 校验失败时 MUST 中断渲染；元素不是 map 或 string 时 MUST 中断渲染。

`old.endpointPort` 返回空内容的元素 MUST 丢弃，重复的完整对象 MUST 去重。去重、去空后的 `ports` 数量为 0 时 MUST 不输出 `ports` 字段；数量 MUST 不超过 100，超过时 MUST 中断渲染。

#### Scenario: string 端口

- **WHEN** `ports` 元素为 `80/TCP#http` 或 `80`
- **THEN** 分别解析为包含 `port`、可选 `protocol`、`name`、`appProtocol` 的 EndpointPort 对象并由 `old.endpointPort` 渲染

#### Scenario: map 端口

- **WHEN** `ports` 元素为包含 `port` 的 map
- **THEN** 该 map 交给 `old.endpointPort` 渲染

#### Scenario: 去重与去空

- **WHEN** map 与 string 归一化后得到相同完整对象，或多个元素渲染为空
- **THEN** 相同对象只保留一个，空结果不输出

#### Scenario: 空 ports

- **WHEN** `ports` 缺失、为空列表或全部结果为空
- **THEN** 输出不包含 `ports` 字段

#### Scenario: 数量上限

- **WHEN** 去重、去空后的 `ports` 数量为 101
- **THEN** 渲染中断

#### Scenario: 非法容器、string 或元素类型

- **WHEN** `ports` 不是列表、string 端口不匹配 `<port>[/protocol][#name][@appProtocol]`，或 `ports` 元素不是 map 或 string
- **THEN** 渲染中断

## 非目标

- 不在本 change 中创建或实现 `definitions.endpoint`；其内部字段和输出正确性由该依赖负责，验证时使用临时 fixture。
- 不修改 `definitions.endpointSubset.normalize` 的既有行为。
- 不验证 `definitions.endpoint` 的内部字段或业务语义；其输出仅按 YAML 解析保护处理。
