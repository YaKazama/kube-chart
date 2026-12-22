---
updated_at: "2026-12-22T02:18:58Z"
---

# 修复 gateway-api 模板直白写法与渲染问题规格

## ADDED Requirements

### Requirement: Gateway API LabelSelector 复用原生定义

Gateway API `routeNamespaces` 与 `listenerNamespaces` 的 `selector` MUST 按 Kubernetes 原生 `definitions.labelSelector` 契约渲染。非空 `selector` 的 `matchExpressions` MUST 接受字符串简写或原生对象数组，`matchLabels` MUST 为必填且非空的字符串键值映射，输出字段顺序 MUST 为 `matchExpressions → matchLabels`；`from` 为 `Selector` 时 `selector` MUST 提供；空 `selector` 对象 MUST 输出 `{}`；字段非法、`matchLabels` 缺失或为空时渲染 MUST 中断。

#### Scenario: 非空 selector 复用原生 LabelSelector

- **WHEN** `from` 为 `Selector` 且 `selector` 提供 `matchLabels` 与非空 `matchExpressions`
- **THEN** 渲染 MUST 成功，按 `matchExpressions → matchLabels` 顺序输出对应字段

#### Scenario: matchExpressions 接受字符串简写

- **WHEN** `selector.matchExpressions` 包含字符串简写元素
- **THEN** 渲染 MUST 成功并按原生 LabelSelector 规则归一化输出

#### Scenario: 缺少或空 matchLabels 中断

- **WHEN** `selector` 缺少 `matchLabels` 或 `matchLabels` 为空
- **THEN** 渲染 MUST 中断

#### Scenario: from 为 Selector 时缺少 selector 中断

- **WHEN** `from` 为 `Selector` 且未提供 `selector`
- **THEN** 渲染 MUST 中断

#### Scenario: 空 selector 输出空对象

- **WHEN** `selector` 为空对象 `{}`
- **THEN** 渲染 MUST 输出 `selector: {}` 且 MUST NOT 中断

## MODIFIED Requirements

### Requirement: Gateway API 路由 useDefaultGateways 校验

HTTPRoute、GRPCRoute、TCPRoute、TLSRoute 与 UDPRoute 的 Spec 字段片段 MUST 对可选字段 `useDefaultGateways` 执行统一校验：字段缺失或值为 YAML `null` 时 MUST 视为未设置并省略该字段；字段值为大小写不敏感的 `All` 或 `None` 时 MUST 归一化为官方拼写 `All` 或 `None` 并输出；字段显式提供为空字符串或仅空白字符串时，渲染 MUST 中断；其他非法枚举或非字符串类型 MUST 中断。

#### Scenario: 经 `.Context` 传入空字符串或仅空白字符串中断

- **WHEN** 将 `useDefaultGateways: ""` 或仅空白字符串经 `.Context` 注入并渲染上述任一 Gateway API 路由资源
- **THEN** 渲染 MUST 中断

#### Scenario: 经 `.Context` 传入 `null` 时省略

- **WHEN** 将 `useDefaultGateways: null` 经 `.Context` 注入并渲染上述任一 Gateway API 路由资源
- **THEN** 渲染 MUST 成功且输出不包含 `useDefaultGateways` 字段

#### Scenario: 缺失时省略

- **WHEN** 未提供 `useDefaultGateways`
- **THEN** 渲染 MUST 成功且输出不包含 `useDefaultGateways` 字段

#### Scenario: 合法枚举大小写不敏感归一化

- **WHEN** `useDefaultGateways` 为 `All`、`None` 或任意大小写的 `all`、`none`
- **THEN** 渲染 MUST 输出对应的官方拼写 `All` 或 `None`

#### Scenario: 非法枚举或无效类型中断

- **WHEN** `useDefaultGateways` 为 `All`、`None` 之外的其他值或非字符串类型
- **THEN** 渲染 MUST 中断

### Requirement: Gateway API v1.7 官方约束补全

Gateway API 模板 MUST 在渲染时执行以下官方约束：当 `HTTPRouteTimeouts` 的 `request` 与 `backendRequest` 同时提供时，`backendRequest` MUST 不大于 `request`；`FrontendTLSValidation.caCertificateRefs` 中 `group` 为 `certificates.k8s.io` 且 `kind` 为 `ClusterTrustBundle` 的引用 MUST NOT 设置 `namespace`；任一 `BackendObjectReference` 引用（`BackendRef`、`HTTPBackendRef`、`GRPCBackendRef`、`HTTPRequestMirrorFilter.backendRef` 或 `HTTPExternalAuthFilter.backendRef`）中 `group` 为 `gateway.networking.x-k8s.io` 且 `kind` 为 `XBackend` 时 MUST NOT 设置 `port`。违反上述约束时，渲染 MUST 中断。

#### Scenario: `HTTPRouteTimeouts` 的 `backendRequest` 大于 `request` 时中断

- **WHEN** `request` 与 `backendRequest` 同时提供且 `backendRequest` 大于 `request`
- **THEN** 渲染 MUST 中断

#### Scenario: `HTTPRouteTimeouts` 的 `backendRequest` 不大于 `request` 时保留

- **WHEN** `request` 与 `backendRequest` 同时提供且 `backendRequest` 不大于 `request`
- **THEN** 渲染 MUST 成功并输出两个字段

#### Scenario: `ClusterTrustBundle` 引用设置 `namespace` 时中断

- **WHEN** `caCertificateRefs` 中某引用的 `group` 为 `certificates.k8s.io`、`kind` 为 `ClusterTrustBundle` 且设置了 `namespace`
- **THEN** 渲染 MUST 中断

#### Scenario: `ClusterTrustBundle` 引用未设置 `namespace` 时保留

- **WHEN** `caCertificateRefs` 中某引用的 `group` 为 `certificates.k8s.io`、`kind` 为 `ClusterTrustBundle` 且未设置 `namespace`
- **THEN** 渲染 MUST 成功并保留该引用

#### Scenario: `XBackend` 引用设置 `port` 时中断

- **WHEN** 任一 `BackendObjectReference` 引用的 `group` 为 `gateway.networking.x-k8s.io`、`kind` 为 `XBackend` 且设置了 `port`
- **THEN** 渲染 MUST 中断

#### Scenario: `XBackend` 引用未设置 `port` 时保留

- **WHEN** 任一 `BackendObjectReference` 引用的 `group` 为 `gateway.networking.x-k8s.io`、`kind` 为 `XBackend` 且未设置 `port`
- **THEN** 渲染 MUST 成功并保留该引用

### Requirement: Gateway API 路由示例输入与说明一致

Gateway API HTTPRoute、GRPCRoute、TCPRoute、UDPRoute 与 TLSRoute 的稳定示例及说明 MUST 与模板的扁平 Spec 字段输入保持一致：Spec 字段 MUST 与元数据字段同层书写，不包含 `spec` 外层嵌套；示例 values MUST 可成功渲染；`useDefaultGateways` 的说明 MUST 与模板行为一致，不得将 `null` 描述为中断，`examples/README.md` 的相应说明 MUST 写明缺失或 `null` 时省略、空字符串、仅空白字符串或非法枚举中断。

#### Scenario: 示例 values 可渲染

- **WHEN** 使用 HTTPRoute、GRPCRoute、TCPRoute、UDPRoute 与 TLSRoute 稳定示例中的 values 渲染对应资源
- **THEN** 渲染 MUST 成功并输出包含固定 `apiVersion`、`kind`、`metadata` 与 `spec` 的资源

#### Scenario: 示例与说明使用扁平输入

- **WHEN** 查看 HTTPRoute、GRPCRoute、TCPRoute、UDPRoute 与 TLSRoute 的稳定示例及说明
- **THEN** 示例与说明 MUST 将 `parentRefs`、`useDefaultGateways`、`rules` 以及 `hostnames`（HTTPRoute、GRPCRoute 与 TLSRoute 包含）与元数据字段同层书写，不要求 `spec` 外层键

#### Scenario: `useDefaultGateways` 说明与实现一致

- **WHEN** 查看 HTTPRoute、GRPCRoute、TCPRoute、UDPRoute、TLSRoute 的稳定示例与 `examples/README.md` 相应说明
- **THEN** 说明 MUST NOT 将 `null` 描述为中断，且 `examples/README.md` MUST 写明缺失或 `null` 时省略、空字符串、仅空白字符串或非法枚举中断

## 非目标

- 除 `Gateway API 路由 useDefaultGateways 校验`、`Gateway API v1.7 官方约束补全` 与 `Gateway API LabelSelector 复用原生定义` 要求的变化外，不改变 Gateway API 模板的可观察输出与失败边界。
- 不修改 Gateway API 之外模板的行为。
- 不新增 Gateway API 字段、默认值或枚举值。
