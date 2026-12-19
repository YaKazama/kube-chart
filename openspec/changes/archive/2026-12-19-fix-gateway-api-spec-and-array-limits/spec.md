---
updated_at: "2026-12-19T15:30:30Z"
---

# 修复 gateway-api 模板 spec 取值与数组限制规格

## Purpose

定义 `templates/extensions/gateway-api` 的 TCPRoute、TLSRoute、UDPRoute 模板在扁平上下文透传、字符串简写归一化以及数组字段去空、去重与数量上限上的可观察行为。

## ADDED Requirements

### Requirement: Route 扁平透传上下文并传递 Spec 模板

TCPRoute、TLSRoute 与 UDPRoute 顶层模板 MUST 将调用上下文直接作为 `.` 委托对应的 Spec 模板 `gateway-api.routing.tcpRouteSpec`、`gateway-api.routing.tlsRouteSpec` 或 `gateway-api.routing.udpRouteSpec`，不得读取或校验 `spec` 键，Spec 字段与 metadata 字段同层扁平输入。Spec 模板 MUST 直接从 `.` 读取 `parentRefs`、`useDefaultGateways`、`rules` 与 TLSRoute 的 `hostnames`，不得读取 `spec` 键；校验失败消息的字段路径 MUST 相对于上下文根且不含 `spec.` 前缀。Route 模板 MUST 校验 Spec 模板返回的 YAML 可解析且非空，并将返回结果作为 map 输出到 `spec` 字段。

#### Scenario: Route 扁平透传上下文并由 Spec 模板直读

- **WHEN** Route 上下文包含与 metadata 同层的 `rules` 等合法 Spec 字段
- **THEN** 输出包含 `spec` 字段，Spec 模板从 `.` 读取 `rules` 等字段并成功渲染

#### Scenario: 扁平必填字段缺失或类型非法

- **WHEN** Route 上下文缺少 `rules` 或 `rules` 为非法类型
- **THEN** Spec 模板中断渲染并报告 `rules` 错误

#### Scenario: Spec 模板直接读取 spec 字段

- **WHEN** 直接调用 Spec 模板并传入不含 `spec` 键的 spec 字段 map
- **THEN** Spec 模板从 `.` 读取字段并成功渲染；传入仅含 `spec` 键而无顶层 `rules` 的 map 时因必填 `rules` 缺失中断

#### Scenario: Spec 模板失败路径不含 spec 前缀

- **WHEN** Spec 模板字段校验失败，例如 `parentRefs` 非数组或 `rules` 缺失
- **THEN** 失败消息字段路径为 `parentRefs`、`rules` 等相对路径，不含 `spec.` 前缀

#### Scenario: 子模板输出失败

- **WHEN** Spec 模板返回非法 YAML 或空输出
- **THEN** Route 模板中断渲染

### Requirement: 引用简写归一化与对象输入边界

Spec 父模板 MUST 在调用 `gateway-api.definitions.parentReference` 与 `gateway-api.definitions.backendRef` 前，将父引用与后端引用字符串简写归一化为对象 map。`gateway-api.definitions.parentReference` 与 `gateway-api.definitions.backendRef` MUST 仅接收顶层字段的引用对象 map，不得接受或解析字符串简写或 `ref` 包装键；字段类型或取值非法时 MUST 中断渲染。

父引用简写 MUST 按 `<name>[@namespace][:port][#sectionName][/kind][/group]` 解析，后端引用简写 MUST 按 `<name>[@namespace][:port][#weight][/kind][/group]` 解析；两种简写 MUST 支持 `/Kind`、`//group`、`/Kind/group`、`/Kind/` 与 `//` 后缀，`/` 后缺少 kind 时 MUST 中断。端口 MUST 为 1～65535，后端权重 MUST 为 0～1000000。

ParentReference 对象 MUST 支持可选 `group`、`kind`、`namespace`、`sectionName`、`port` 与必填 `name`；`group` 允许显式空字符串或 DNS 子域名，`sectionName` 为 DNS 子域名，`name` 为 1～253 字符，`port` 为 1～65535。BackendRef 对象 MUST 支持可选 `group`、`kind`、`namespace`、`port`、`weight` 与必填 `name`；核心组 Service MUST 提供 1～65535 的 `port`，`weight` 为整数 0～1000000 且显式 0 保留。未定义字段 MUST 忽略，字段输出顺序 MUST 与 API 字段顺序一致。

#### Scenario: 父引用字符串简写归一化

- **WHEN** `parentRefs` 包含字符串 `edge@infra:53#dns`
- **THEN** 归一化为含 `name`、`namespace`、`port`、`sectionName` 的 ParentReference 对象并渲染

#### Scenario: 后端引用字符串简写归一化

- **WHEN** 规则字符串简写包含后端 `dns@apps:53#9`
- **THEN** 后端项归一化为 BackendRef 对象并输出 `weight: 9`

#### Scenario: 引用后缀形态

- **WHEN** 简写分别使用 `/Kind`、`//group`、`/Kind/group`、`/Kind/` 或 `//`
- **THEN** 输出对应的显式 `kind`/`group` 字段，空组输出 `group: ""`

#### Scenario: 非法简写

- **WHEN** 简写端口越界、权重越界、`/` 后缺少 kind 或格式不匹配
- **THEN** 中断渲染并标识对应字段路径

#### Scenario: Definitions 拒绝字符串与包装输入

- **WHEN** 直接向 `gateway-api.definitions.parentReference` 或 `gateway-api.definitions.backendRef` 传入字符串或仅含 `ref` 包装键的 map
- **THEN** 中断渲染，不解析字符串简写

#### Scenario: 引用对象字段非法

- **WHEN** 引用对象缺少 `name`、核心组 Service 缺少 `port` 或字段取值非法
- **THEN** 中断渲染并报告对应字段

### Requirement: 数组字段去空、去重与数量上限

`templates/extensions/gateway-api` 下所有数组字段（`parentRefs`、`hostnames`、`rules`、`backendRefs`）MUST 具备元素归一化、去空、去重与数量上限校验：去重 MUST 保留首次出现项，元素数量超过上限或低于下限（含清洗后为空）时 MUST 中断渲染。除 `parentRefs` 父资源选择器重复规则与 `rules` 单规则契约外，去重 MUST 基于归一化或渲染后的完整元素相等；数量上限与下限 MUST 在清洗去重后的结果上统计。

`rules` 数组 MUST 执行单元素上限校验而非多规则合并去重：仅接受字符串简写或恰好含一个规则对象的数组，多项数组 MUST 直接中断渲染。

`parentRefs`（可选，最多 32 项）MUST 接受 ParentReference 对象或字符串简写；缺失、null、空数组或清洗后为空时不输出。重复父资源选择器（补全默认 `group=gateway.networking.k8s.io`、`kind=Gateway` 与 Route 命名空间后身份相同，且 `sectionName` 与 `port` 选择值相同）MUST 去重并保留首次出现项；同一父资源各项 `sectionName`/`port` 字段使用组合不一致时 MUST 中断渲染。

`hostnames`（TLSRoute 必填，1～1024 项）MUST 要求元素为字符串，逐个去除首尾空白并转小写，丢弃空字符串；有效值 MUST 为最长 253 字符、最多单个 `*.` 首标签通配符的 DNS 主机名，且 MUST 拒绝 IPv4 地址；去重后数量 MUST 在 1～1024 之间。

`rules`（必填，恰好 1 项）MUST 接受字符串简写或恰好含一个规则对象的数组；缺失、null、空数组、多项数组或元素非对象时 MUST 中断渲染。规则 `name` 可选，MUST 去除首尾空白并转小写后为 1～253 字符的 DNS 子域名。

`backendRefs`（必填，1～16 项）MUST 在规则字符串简写中把后端字符串项由 Spec 父模板归一化为对象 map，在数组写法中仅接受对象元素；空项 MUST 丢弃，去重后数量 MUST 在 1～16 之间，超过 16 或为 0 时 MUST 中断渲染。

#### Scenario: parentRefs 重复选择器去重

- **WHEN** `parentRefs` 包含归一化后属于同一父资源且选择值相同的重复项，包括字符串简写与对象等价、省略默认值与显式默认值等价
- **THEN** 仅保留首次出现项，数量按去重后结果统计

#### Scenario: parentRefs 选择字段使用不一致

- **WHEN** 同一父资源的各项中一项设置 `sectionName` 而另一项未设置，或 `port` 使用组合不一致
- **THEN** 中断渲染

#### Scenario: parentRefs 数量上限

- **WHEN** `parentRefs` 清洗去重后超过 32 项
- **THEN** 中断渲染；去重后不超过 32 项时正常输出

#### Scenario: hostnames 去空去重与规范化

- **WHEN** TLSRoute `hostnames` 包含大小写或空白差异的重复值及空字符串
- **THEN** 输出小写去重结果且丢弃空项；去重后为 0 项或超过 1024 项时中断

#### Scenario: hostnames 非法主机名

- **WHEN** `hostnames` 包含 IPv4 地址、非法通配符或非法 DNS 域名
- **THEN** 中断渲染

#### Scenario: rules 单规则契约

- **WHEN** `rules` 为多项数组、空数组、null 或元素非对象
- **THEN** 中断渲染；字符串简写与单元素对象数组产生等价规则输出

#### Scenario: backendRefs 去空去重与上限

- **WHEN** 规则字符串简写包含重复或空后端项
- **THEN** 空项丢弃、重复项去重并保留首次出现，数量按清洗后结果校验；去重后超过 16 项或为 0 项时中断

#### Scenario: backendRefs 数组写法元素类型

- **WHEN** 数组写法 `rules[].backendRefs` 包含字符串元素
- **THEN** 中断渲染；对象元素按 BackendRef 校验并渲染

## 非目标

- 不将 `rules` 扩展为多条规则数组。
- 不新增或修改字段集合、枚举值、metadata 规则与固定 `apiVersion`/`kind` 行为。
- 不改变 Route 顶层字段输出顺序 `apiVersion → kind → metadata → spec`。
