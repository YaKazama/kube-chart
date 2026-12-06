---
change-id: core-endpoints
updated_at: "2026-12-06T14:49:54Z"
---

# core.endpoints

## 目标

- 新增 `core.endpoints` 命名模板，渲染 Kubernetes `v1/Endpoints`。
- 创建并处理 `definitions.endpointSubset`、`definitions.endpointAddress`、`definitions.endpointPort`、`definitions.objectReference`。

## 需求

- `core.endpoints` 的调用上下文为根上下文 `.`。
- `apiVersion` 固定 `v1`，`kind` 固定 `Endpoints`。
- `metadata` 委托 `definitions.objectMeta`，透传顶层上下文 `.`；可包含 `.Values`、`.Values.global`、`.Context` 以及 labels、annotations，与其他顶层模板入口一致。
- `subsets` 从根上下文 `.` 读取，为原生 array；每个 subset 的 map 作为上下文传给 `definitions.endpointSubset`，由子模板读取并清洗 `addresses`、`notReadyAddresses`、`ports`。
- `addresses` 归入 ready 地址，`notReadyAddresses` 归入 not-ready 地址，`ports` 归入端口；抽象字符串不再使用 `!` 前缀，也不再按数字开头分类。
- `addresses`、`notReadyAddresses`、`ports` 均支持原生 array 与抽象 string array；同一数组允许 map 与 string 元素混排，逐元素归一化。
- `definitions.endpointSubset` 将每个地址、端口条目归一化为 map 后交给 `definitions.endpointAddress` / `definitions.endpointPort`；`targetRef` 交给 `definitions.objectReference`。
- 清洗只保留下游需要的字段，多余字段继续向下传递，由后续模板自行清洗。
- `core.endpoints` 回收 `definitions.endpointSubset` 回传的内容并去重、去空。
- 非法条目中断渲染：非法 IP（含 K8s API 禁止的 loopback、link-local、link-local multicast）、端口越界、未知协议、未知分隔符、非法 `name` 或 `appProtocol`。

## 期望输入格式

### subset 原生结构

- `subsets`：`EndpointSubset` array；元素可包含 `addresses`、`notReadyAddresses`、`ports`。
- `addresses` / `notReadyAddresses`：`EndpointAddress` array，元素字段为 `ip`（必填）、`hostname`、`nodeName`、`targetRef`。
- `ports`：`EndpointPort` array，元素字段为 `port`（必填）、`protocol`、`name`、`appProtocol`。
- `targetRef`：`ObjectReference`，字段为 `name`、`namespace`、`kind`、`apiVersion`、`uid`、`resourceVersion`、`fieldPath`，全部可选。

### 地址简写

- `<ip>[,hostname][@nodeName] [target (<name>, <namespace>, <kind>, <apiVersion>, <uid>, <resourceVersion>, <fieldPath>)]`
  - `<ip>` 必填；`target` 为固定限定词，其后小括号内容全部可选，字段集合与实际 API 定义的 `ObjectReference` 一致且只有一组；按 `name`、`namespace`、`kind`、`apiVersion`、`uid`、`resourceVersion`、`fieldPath` 的位置捕获，未填写内容得到空字符串。
  - 正则推导需考虑字段枚举值，便于分词。
  - `<ip>[,hostname][@nodeName]` 内部分隔符分别为 `,` 和 `@`，不带空格或其他特殊字符；其余位置统一使用空格或逗号。
  - 未知分隔符中断渲染。
  - IP 校验包含 IPv4/IPv6 语法及 K8s API 的 loopback（127.0.0.0/8、::1）、link-local（169.254.0.0/16、fe80::/10）、link-local multicast（224.0.0.0/24、ff02::/16）限制。

### 端口简写

- `<port>[/protocol][#name][@appProtocol]`
  - `<port>` 必填，范围 1-65535。
  - `protocol` 可选，取值为 `TCP`、`UDP`、`SCTP`（输入大小写不敏感，输出官方拼写）；省略时不输出，由 API 默认 `TCP` 生效。
  - `name` 按 DNS_LABEL 校验；`appProtocol` 按 Kubernetes label 语法校验。
  - 未知协议、未知分隔符、端口越界、非法 `name` 或 `appProtocol` 中断渲染。
  - 字段键决定条目类型；与字段不匹配的简写按非法条目中断。

## 约束

- 清洗遵循最小字段原则，禁止过度清洗。
- `metadata.name` 必须与 Service 资源同名的说明只写入注释，不进入代码校验。
- 去重、去空只作用于 `core.endpoints` 回收的 `definitions.endpointSubset` 回传内容。

## 非目标

- 不校验 `metadata.name` 与 Service 名称一致。
- 不涉及 Endpoints 以外的资源模板。

## 验收

- `helm template` 渲染出 `v1/Endpoints`，`apiVersion`、`kind` 为固定值，`metadata` 来自顶层上下文 `.`。
- 原生 array 与抽象 string array（含逐元素混排）均生成预期的 `subsets`。
- `addresses`、`notReadyAddresses`、`ports` 按字段键归属，不存在 `!` 前缀或数字开头分类。
- 地址 target 与原生 `targetRef` 均由 `definitions.objectReference` 渲染。
- 非法 IP、端口越界、未知协议、未知分隔符、非法 `name` 或 `appProtocol` 中断渲染。
- `protocol` 缺省时字段不输出。
- 回收的 subsets 完成去重、去空。
- 四个 definitions 模板均已创建并被调用。

## 开放问题

- 无。
