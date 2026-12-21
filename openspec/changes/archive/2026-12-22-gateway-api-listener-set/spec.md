---
updated_at: "2026-12-21T16:05:24Z"
---

# Gateway API ListenerSet 支持规格

## Purpose

为 Helm library Chart 提供 Gateway API v1 `ListenerSet` 资源及关联定义的渲染能力。

## ADDED Requirements

### Requirement: ListenerSet 资源渲染

系统 MUST 提供 `gateway-api.infrastructure.listenerSet` 命名模板，渲染 `gateway.networking.k8s.io/v1` 的 `ListenerSet` 资源。输出 MUST 按 `apiVersion`、`kind`、`metadata`、`spec` 的官方字段顺序排列：`apiVersion` MUST 固定为 `gateway.networking.k8s.io/v1`，`kind` MUST 固定为 `ListenerSet`，`metadata` MUST 按共享 ObjectMeta 规则输出命名空间级资源元数据，`spec` MUST 按 `ListenerSetSpec` 字段行为输出。输出 MUST NOT 包含 `status`，输入中未定义的字段 MUST 被忽略；`metadata` 缺少可用名称或 `spec` 必填内容缺失时 MUST 中断渲染。

#### Scenario: 渲染最小 ListenerSet

- **WHEN** 输入包含合法对象元数据（至少提供 `name` 或 `fullname`）、仅含必填 `name` 的 `parentRef`，以及 1 个仅含必填 `name`、`port`、`protocol` 的 `listeners` 项
- **THEN** 输出依次包含固定 `apiVersion`、固定 `kind`、`metadata` 与 `spec`，其中不包含 `status`

#### Scenario: 忽略 status 与未定义字段

- **WHEN** 输入包含 `status` 或任何未定义字段
- **THEN** 渲染成功且输出不包含 `status` 或未定义字段

#### Scenario: 必填内容缺失

- **WHEN** 对象元数据缺少可用名称，或 `spec` 缺少 `parentRef` 或 `listeners`
- **THEN** 渲染中断

### Requirement: ListenerSetSpec 字段渲染

系统 MUST 提供 `gateway-api.infrastructure.listenerSetSpec` 命名模板，按 `parentRef`、`listeners` 的官方字段顺序渲染 `ListenerSetSpec` 字段片段。`parentRef`（`ParentGatewayReference`，必填）MUST 接受原生对象或 `parentRef 抽象简写` 规定的字符串格式，并按 `ParentGatewayReference` 字段行为渲染；空白字符串、空对象与 `null` MUST 中断渲染。`listeners`（`ListenerEntry array`，必填）MUST 仅接受原生对象数组，保持输入顺序，长度为 1～64 项，逐项按 `ListenerEntry` 字段行为渲染；元素 MUST NOT 为字符串简写、`null` 或空对象。`listeners[].name` 归一化后 MUST 在 `ListenerSet` 内唯一。必填字段缺失、类型非法、抽象简写非法或数量越界时 MUST 中断渲染；未定义字段 MUST 忽略。

#### Scenario: 按官方顺序渲染

- **WHEN** 输入提供合法的 `parentRef` 与 1～64 项 `listeners`
- **THEN** 输出先 `parentRef` 后 `listeners`，且 `listeners` 顺序与输入一致

#### Scenario: listeners 数量边界

- **WHEN** `listeners` 为 0 项、缺失或超过 64 项
- **THEN** 渲染中断

#### Scenario: listeners 名称重复

- **WHEN** 两个 `listeners` 项归一化后的 `name` 相同
- **THEN** 渲染中断

#### Scenario: listeners 非原生格式

- **WHEN** `listeners` 元素为字符串简写、`null` 或空对象
- **THEN** 渲染中断

### Requirement: parentRef 抽象简写

`parentRef` MUST 接受抽象简写字符串，格式为 `<name>[@namespace][/kind][/group]`：

- `name` 必填，去除首尾空白后为 1～253 字符，且不含空白、`@`、`:`、`#`、`/`、`,`、`=`、`>`；保留原拼写。
- `@namespace` 可选，`namespace` 为 1～63 字符的单个 DNS 标签（字母、数字和连字符）；去除首尾空白并转小写。
- `/kind` 可选，`kind` 为 1～63 字符且以字母开头、只含字母、数字和连字符；允许 `//group` 形式只指定 group；`/` 后缺少 kind 时 MUST 中断渲染。
- `/group` 可选，`group` 为最长 253 字符的 DNS 子域或空字符串；`/kind/` 与 `//` MUST 保留显式空 `group`。
- 抽象简写 MUST 拒绝 `:port` 与 `#sectionName` 段；空白字符串、不符合格式或不能解码为字符串时 MUST 中断渲染。
- 归一化后仅保留已提供的字段，不补全 `group`、`kind` 或 `namespace` 的默认值；字段值校验与渲染输出 MUST 遵循 `ParentGatewayReference 字段渲染`。

#### Scenario: 渲染完整抽象简写

- **WHEN** `parentRef` 为 `edge@infra/Gateway/gateway.networking.k8s.io`
- **THEN** 输出按 `group`、`kind`、`name`、`namespace` 顺序包含 `gateway.networking.k8s.io`、`Gateway`、`edge` 与 `infra`

#### Scenario: 省略可选段

- **WHEN** `parentRef` 为 `edge`
- **THEN** 输出仅包含 `name: "edge"`，不补全 `group`、`kind` 或 `namespace`

#### Scenario: 显式空组

- **WHEN** `parentRef` 为 `edge/Gateway/` 或 `edge//`
- **THEN** 输出包含空字符串 `group: ""`

#### Scenario: 拒绝 port 与 sectionName 段

- **WHEN** `parentRef` 包含 `:port`（如 `edge:80`）或 `#sectionName`（如 `edge#web`）
- **THEN** 渲染中断

#### Scenario: 拒绝非法抽象简写

- **WHEN** `parentRef` 为空白字符串、`edge/`（`/` 后缺少 kind）或不符合 `<name>[@namespace][/kind][/group]` 格式
- **THEN** 渲染中断

### Requirement: ParentGatewayReference 字段渲染

系统 MUST 提供 `gateway-api.definitions.parentGatewayReference` 命名模板，仅接受原生对象格式，并按 `group`、`kind`、`name`、`namespace` 的官方字段顺序渲染字段片段。

- `group`（`Group`，可选）：默认 `gateway.networking.k8s.io`。省略或 `null` 时 MUST 不输出；显式空字符串 MUST 输出为空字符串；非空输入 MUST 去除首尾空白并转为小写，应符合最长 253 字符的官方 `Group` 格式（DNS 子域），非法时 MUST 中断渲染。
- `kind`（`Kind`，可选）：默认 `Gateway`。省略或 `null` 时 MUST 不输出；提供时 MUST 去除首尾空白，为 1～63 字符且符合官方 `Kind` 格式（以字母开头、仅含字母、数字和连字符），并保留原大小写拼写；空字符串或非法时 MUST 中断渲染。
- `name`（`ObjectName`，必填）：MUST 去除首尾空白，为 1～253 字符并保留原拼写；缺失、`null`、空白或超长时 MUST 中断渲染。
- `namespace`（`Namespace`，可选）：省略或 `null` 时 MUST 不输出；提供时 MUST 去除首尾空白并转为小写，为 1～63 字符的单个 DNS 标签；空字符串或非法时 MUST 中断渲染。
- 未定义字段 MUST 忽略；MUST NOT 输出 `sectionName` 或 `port`。

#### Scenario: 渲染全部字段

- **WHEN** 输入包含 `group: ""`、`kind: "Gateway"`、`name: "edge"` 与 `namespace: "infra"`
- **THEN** 输出按 `group`、`kind`、`name`、`namespace` 顺序包含这四个字段，其中 `group` 为空字符串

#### Scenario: 仅提供必填字段

- **WHEN** 输入仅包含 `name: "edge"`
- **THEN** 输出仅包含 `name`，不补全 `group`、`kind` 或 `namespace` 的默认值

#### Scenario: 归一化字段

- **WHEN** 输入包含首尾空白或大写的 `group`、`namespace`
- **THEN** 这两个字段去除首尾空白并转小写输出，`kind` 与 `name` 去除首尾空白并保留拼写

#### Scenario: 非法字段

- **WHEN** `name` 缺失、为 `null`、空白或超过 253 字符，或 `group`、`kind`、`namespace` 不符合格式或长度要求
- **THEN** 渲染中断

#### Scenario: 不输出其他定义字段

- **WHEN** 输入包含 `sectionName` 或 `port`
- **THEN** 输出不包含这些字段

### Requirement: ListenerEntry 字段渲染

系统 MUST 提供 `gateway-api.definitions.listenerEntry` 命名模板，按 `name`、`hostname`、`port`、`protocol`、`tls`、`allowedRoutes`、`filters` 的官方字段顺序渲染 `ListenerEntry` 字段片段，其字段级行为 MUST 与 `Listener` 的同名字段一致：

- `name`（`SectionName`，必填）：去除首尾空白并转小写，为 1～253 字符的 DNS 子域名；非法时 MUST 中断渲染。
- `hostname`（`Hostname`，可选）：去除首尾空白并转小写，为最长 253 字符的精确域名或单个通配符首标签，并 MUST 拒绝 IP 地址；省略时不输出。
- `port`（`PortNumber`，必填）：1～65535 的整数，接受整数或纯整数字符串并 MUST 拒绝小数；非法时 MUST 中断渲染。
- `protocol`（`ProtocolType`，必填）：1～255 字符；核心协议 `HTTP`、`HTTPS`、`TLS`、`TCP`、`UDP` 大小写不敏感并 MUST 归一化为官方大写，或 MUST 符合官方 `<dns-subdomain>/<path>` 自定义协议格式；非法时 MUST 中断渲染。
- `tls`（`ListenerTLSConfig`，可选）：仅接受原生对象；`protocol` 为 `HTTPS` 或 `TLS` 时必填，`protocol` 为 `HTTP`、`TCP` 或 `UDP` 时禁止；字段行为 MUST 沿用 `ListenerTLSConfig` 既有规则，包括 `mode` 归一化、`certificateRefs` 最多 64 项且生效 `mode` 为 `Terminate` 时至少 1 项、`options` 最多 16 项。
- `allowedRoutes`（`AllowedRoutes`，可选）：仅接受原生对象，空对象或 `null` 时省略；字段行为 MUST 沿用 `AllowedRoutes` 既有规则，包括 `namespaces`（`from` 归一化，`Selector` 时必填 `selector`）与 `kinds` 最多 8 项。
- `filters`（`ListenerFilters`，可选，实验性）：仅接受原生对象，仅 `protocol` 为 `HTTP` 或 `HTTPS` 时允许；字段行为 MUST 沿用 `ListenerFilters` 既有规则，包括 `requests` 最多 16 项。
- 未定义字段 MUST 忽略；可选字段省略时 MUST 不补全 API 默认值；字段非法、类型非法或跨字段约束冲突时 MUST 中断渲染。

#### Scenario: 渲染完整 ListenerEntry

- **WHEN** 输入提供合法的 `name`、`hostname`、`port`、`protocol`、`tls`、`allowedRoutes` 与 `filters`
- **THEN** 输出包含全部已提供字段，且该模板直接渲染时字段顺序为 `name`、`hostname`、`port`、`protocol`、`tls`、`allowedRoutes`、`filters`

#### Scenario: 仅提供必填字段

- **WHEN** 输入仅包含合法 `name`、`port` 与 `protocol`
- **THEN** 输出仅包含 `name`、`port`、`protocol`，不补全可选字段或默认值

#### Scenario: 协议与 tls 约束

- **WHEN** `protocol` 为 `HTTPS` 或 `TLS` 且未提供 `tls`，或 `protocol` 为 `HTTP`、`TCP` 或 `UDP` 且提供了 `tls`
- **THEN** 渲染中断

#### Scenario: filters 协议约束

- **WHEN** `protocol` 不是 `HTTP` 或 `HTTPS` 且提供了 `filters`
- **THEN** 渲染中断

#### Scenario: 字段与嵌套上限非法

- **WHEN** `name`、`hostname`、`port` 或 `protocol` 非法，或 `allowedRoutes.kinds` 超过 8 项、`tls.certificateRefs` 超过 64 项、`tls.options` 超过 16 项、`filters.requests` 超过 16 项，或生效 `mode` 为 `Terminate` 时缺少 `certificateRefs`
- **THEN** 渲染中断

### Requirement: 原生格式约束

系统 MUST 除 `parentRef` 抽象简写外，对所有新增模板的输入仅接受原生格式：`listeners` 与新增模板直接处理的 `tls`、`allowedRoutes`、`filters` 等对象字段 MUST NOT 接受字符串简写；`listeners`、`allowedRoutes.kinds`、`tls.certificateRefs`、`filters.requests` 等数组 MUST 仅接受原生对象元素并拒绝字符串简写与 `null`；`parentRef` 仅额外接受 `parentRef 抽象简写` 规定的字符串格式；既有共享定义内部的输入行为保持不变。输入不是原生格式时 MUST 中断渲染。

#### Scenario: 对象字段使用字符串简写

- **WHEN** `tls`、`allowedRoutes`、`filters` 或其他对象字段以字符串简写提供
- **THEN** 渲染中断

#### Scenario: 数组元素不是对象

- **WHEN** `listeners`、`allowedRoutes.kinds`、`tls.certificateRefs` 或 `filters.requests` 的元素为字符串简写或 `null`
- **THEN** 渲染中断

## 非目标

- 不渲染 `ListenerSet.status`、`ListenerEntryStatus`、`ListenerStatus` 或其他状态结构。
- 不把 `group`、`kind`、`tls.mode`、`allowedRoutes.namespaces.from` 等 API 默认值补全到输出。
- 不提供除 `parentRef` 抽象简写外的字符串简写或其他非原生输入格式的兼容解析。
- 不修改 Gateway、GatewayClass 及现有共享定义模板的既有行为。
