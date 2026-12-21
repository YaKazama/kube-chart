---
updated_at: "2026-12-21T15:07:09Z"
---

# Gateway API Gateway规格

## Purpose

为 library Chart 提供 Gateway API v1.7 `Gateway` 资源的原生结构渲染与校验能力，输出不含 `status` 的 Kubernetes YAML。

## ADDED Requirements

### Requirement: Gateway 资源输出与元数据

系统 MUST 固定输出 `apiVersion: "gateway.networking.k8s.io/v1"` 与 `kind: "Gateway"`，MUST 通过 ObjectMeta 渲染 `metadata`，MUST 将 `spec` 作为必填对象渲染，MUST 忽略输入中的 `status`，且 MUST 不输出文档分隔符或其他资源。

#### Scenario: 渲染最小 Gateway

- **WHEN** 输入包含 `name`、`gatewayClassName` 与至少一个 `listeners` 项。
- **THEN** 输出按 `apiVersion`、`kind`、`metadata`、`spec` 顺序包含这些字段，且不包含 `status`。

#### Scenario: 缺少 spec 必填字段

- **WHEN** 输入缺少 `gatewayClassName` 或缺少 `listeners`，或 `listeners` 为空。
- **THEN** 渲染中断并报告对应必填字段缺失或为空。

#### Scenario: 输入 status 被忽略

- **WHEN** 输入包含 `status` 字段。
- **THEN** 输出中不出现 `status`。

### Requirement: GatewaySpec 字段顺序与必填约束

系统 MUST 按 `gatewayClassName`、`listeners`、`addresses`、`infrastructure`、`allowedListeners`、`tls`、`defaultScope` 的官方字段顺序渲染 GatewaySpec。`gatewayClassName` MUST 为 1～253 字符的 ObjectName 字符串；`listeners` MUST 为 1～64 项的 Listener 对象数组；`defaultScope` MUST 为枚举 `All` 或 `None`（输入不区分大小写并归一化为官方拼写）。未提供的可选字段 MUST 省略。

#### Scenario: 按官方顺序渲染全部字段

- **WHEN** 输入同时提供 GatewaySpec 全部字段的合法值。
- **THEN** 输出字段顺序与官方 GatewaySpec 字段表一致。

#### Scenario: 校验 gatewayClassName 与 listeners 数量

- **WHEN** `gatewayClassName` 为空或超过 253 字符，或 `listeners` 超过 64 项。
- **THEN** 渲染中断并报告对应字段错误。

#### Scenario: defaultScope 枚举归一化与非法值

- **WHEN** `defaultScope` 为 `all` 或 `none`（任意大小写）。
- **THEN** 输出 `All` 或 `None`；若为其他值、空字符串或非法类型，则中断渲染。

### Requirement: GatewaySpecAddress 地址项校验

系统 MUST 将 `spec.addresses` 作为可选的 GatewaySpecAddress 对象数组渲染，最多 16 项，并保持输入顺序。每个地址项 MUST 按 `type`、`value`、`routability` 顺序渲染：`type` 可选，接受 `Hostname`、`IPAddress`、`NamedAddress`（输入不区分大小写并归一化为官方拼写）或符合官方 AddressType 格式的 `<dns-subdomain>/<path>` 自定义值，总长 1～253；`value` 可选，为不超过 253 字符的字符串；`routability` 为实验性可选字段，接受空值、`Cluster`（归一化为官方拼写）或 `<dns-subdomain>/<suffix>`，总长不超过 253，且前缀不得为 `k8s.io` 或以 `.k8s.io` 结尾。

#### Scenario: 渲染原生地址项

- **WHEN** `addresses` 提供 `type: IPAddress`、`value: 1.2.3.4` 及 `routability: Cluster`。
- **THEN** 输出按 `type`、`value`、`routability` 顺序渲染，且保留对应值。

#### Scenario: 地址项数量与格式非法

- **WHEN** `addresses` 超过 16 项，元素不是对象，`type` 不符合允许格式，或 `routability` 使用保留的 `k8s.io` 前缀。
- **THEN** 渲染中断并报告 `addresses` 下标与字段错误。

### Requirement: GatewayInfrastructure 基础设施配置

系统 MUST 将 `spec.infrastructure` 作为可选的 GatewayInfrastructure 对象渲染，并按 `labels`、`annotations`、`parametersRef` 顺序输出。`labels` 为可选字符串映射，最多 8 项，键 MUST 符合 LabelKey，值 MUST 符合 LabelValue（0～63 字符）；`annotations` 为可选字符串映射，最多 16 项，键 MUST 符合 AnnotationKey，值长度 MUST 为 0～4096 字符；`parametersRef` 为可选 LocalParametersReference 原生对象，按 `group`、`kind`、`name` 顺序渲染，其中 `group` 必填且允许显式空字符串或 DNS 子域名（最长 253），`kind` 必填且符合 1～63 字符 Kind 格式，`name` 必填且为 1～253 字符。空对象或 `null` MUST 作为未提供处理。

#### Scenario: 渲染基础设施配置

- **WHEN** `infrastructure` 提供合法的 `labels`、`annotations` 与 `parametersRef`。
- **THEN** 输出按 `labels`、`annotations`、`parametersRef` 顺序渲染。

#### Scenario: 基础设施约束非法

- **WHEN** `labels` 超过 8 项或键值格式非法，`annotations` 超过 16 项或值超过 4096 字符，或 `parametersRef` 为字符串简写、缺少必填字段。
- **THEN** 渲染中断并报告对应字段错误。

### Requirement: AllowedListeners 与 ListenerNamespaces 命名空间选择

系统 MUST 将 `spec.allowedListeners` 作为可选 AllowedListeners 对象渲染。`namespaces` 为可选 ListenerNamespaces 对象，按 `from`、`selector` 顺序输出：`from` 为可选枚举 `All`、`Selector`、`Same`、`None`（输入不区分大小写并归一化为官方拼写）；`selector` 为可选 LabelSelector 对象；当 `from` 为 `Selector` 时 `selector` MUST 提供，否则 MUST 中断。

#### Scenario: 渲染 AllowedListeners

- **WHEN** `allowedListeners.namespaces.from` 为 `same` 且 `selector` 为合法选择器。
- **THEN** 输出 `from: Same` 与对应 `selector`，顺序为 `from`、`selector`。

#### Scenario: from 为 Selector 但缺少 selector

- **WHEN** `allowedListeners.namespaces.from` 为 `Selector` 且未提供 `selector`。
- **THEN** 渲染中断并报告 `selector` 缺失。

### Requirement: LabelSelector 原生选择器

系统 MUST 将 LabelSelector 作为原生对象渲染，按 `matchExpressions`、`matchLabels` 顺序输出。`matchExpressions` 可选，为对象数组；每个元素按 `key`、`operator`、`values` 顺序渲染：`key` 必填且符合标签键格式，`operator` 必填且为 `In`、`NotIn`、`Exists`、`DoesNotExist`（输入不区分大小写并归一化），`values` 可选字符串数组；`operator` 为 `In` 或 `NotIn` 时 `values` MUST 非空，为 `Exists` 或 `DoesNotExist` 时 `values` MUST 为空或省略。`matchLabels` 可选，为字符串键值映射。两个字段均可省略；字符串简写元素 MUST 被拒绝。

#### Scenario: 原生 matchLabels 与 matchExpressions

- **WHEN** 输入提供 `matchLabels` 以及包含 `key`、`operator`、`values` 的 `matchExpressions` 对象。
- **THEN** 输出按 `matchExpressions`、`matchLabels` 顺序渲染，不改变输入的对象结构。

#### Scenario: 选择器操作符与 values 冲突

- **WHEN** `operator` 为 `In` 且 `values` 为空，或 `operator` 为 `Exists` 且提供非空 `values`。
- **THEN** 渲染中断并报告对应元素的 `values` 错误。

### Requirement: Listener 字段与跨字段约束

系统 MUST 将每个 Listener 按 `name`、`hostname`、`port`、`protocol`、`tls`、`allowedRoutes`、`filters` 顺序渲染。`name` MUST 为 1～253 字符的 DNS 子域名（输入归一化为小写）且在 Gateway 内唯一；`hostname` 可选，为合法 Hostname，最长 253，拒绝 IP 地址（输入归一化为小写）；`port` MUST 为 1～65535 的端口整数；`protocol` MUST 为 1～255 字符，接受核心协议 `HTTP`、`HTTPS`、`TLS`、`TCP`、`UDP`（输入不区分大小写并归一化为官方大写）或官方格式的 `<dns-subdomain>/<path>` 自定义协议；`tls` 在协议为 `HTTPS` 或 `TLS` 时 MUST 提供，在协议为 `HTTP`、`TCP` 或 `UDP` 时 MUST 不提供；`allowedRoutes` 可选；`filters` 仅当协议为 `HTTP` 或 `HTTPS` 时可提供。`listeners` 数组 MUST 保持输入顺序。

#### Scenario: 渲染 HTTP 与 HTTPS Listener

- **WHEN** 输入包含合法 HTTP Listener 与带 `tls` 的 HTTPS Listener。
- **THEN** 输出按官方字段顺序渲染，HTTPS 保留 `tls`，HTTP 不含 `tls`。

#### Scenario: 协议与 tls 冲突或缺失

- **WHEN** 协议为 `HTTPS` 或 `TLS` 但缺少 `tls`，或协议为 `HTTP`、`TCP` 或 `UDP` 却提供 `tls`。
- **THEN** 渲染中断并报告 `tls` 与 `protocol` 的约束冲突。

#### Scenario: 协议为 HTTP 时提供 filters

- **WHEN** 协议为 `HTTP` 或 `HTTPS` 并提供 `filters`。
- **THEN** 输出 `filters`；若协议为 `TCP`、`UDP` 或自定义协议且提供 `filters`，则中断渲染。

#### Scenario: Listener 名称重复

- **WHEN** 两个 Listener 的 `name` 归一化后相同。
- **THEN** 渲染中断并报告重复名称。

### Requirement: ListenerTLSConfig 与 SecretObjectReference

系统 MUST 将 Listener 的 `tls` 按 `mode`、`certificateRefs`、`options` 顺序渲染。`mode` 可选，为枚举 `Terminate` 或 `Passthrough`（输入不区分大小写并归一化），缺省语义为 `Terminate`；当生效模式为 `Terminate` 时 `certificateRefs` MUST 至少包含 1 项，最多 64 项，每项为 SecretObjectReference 原生对象；`Passthrough` 模式下 `certificateRefs` 可选。`options` 可选，为最多 16 项的字符串映射，键 MUST 符合 AnnotationKey，值长度 MUST 为 0～4096 字符。SecretObjectReference MUST 按 `group`、`kind`、`name`、`namespace` 顺序渲染：`group` 可选且允许显式空字符串或 DNS 子域名，`kind` 可选且符合 Kind 格式，`name` 必填且为 1～253 字符，`namespace` 可选且符合 Namespace 格式。

#### Scenario: Terminate 模式渲染证书引用

- **WHEN** `mode` 为 `Terminate` 且 `certificateRefs` 提供至少一个合法 SecretObjectReference。
- **THEN** 输出按 `mode`、`certificateRefs`、`options` 顺序渲染，并保留显式空 `group`。

#### Scenario: Terminate 缺少 certificateRefs

- **WHEN** `mode` 缺省或为 `Terminate` 且 `certificateRefs` 为空。
- **THEN** 渲染中断并报告 `certificateRefs` 必填。

#### Scenario: certificateRefs 超过 64 项或 SecretObjectReference 非法

- **WHEN** `certificateRefs` 超过 64 项，或引用为字符串简写、缺少 `name` 或出现非法 `namespace`。
- **THEN** 渲染中断并报告对应字段或下标错误。

### Requirement: AllowedRoutes 与 RouteGroupKind

系统 MUST 将 `allowedRoutes` 按 `namespaces`、`kinds` 顺序渲染。`namespaces` 为可选 RouteNamespaces 对象，按 `from`、`selector` 顺序输出：`from` 可选枚举 `All`、`Selector`、`Same`（输入不区分大小写并归一化）；`selector` 为可选 LabelSelector 原生对象；当 `from` 为 `Selector` 时 `selector` MUST 提供。`kinds` 为可选 RouteGroupKind 对象数组，最多 8 项并保持输入顺序；每个 RouteGroupKind 按 `group`、`kind` 顺序渲染，`group` 可选，允许显式空字符串或 DNS 子域名（最长 253），`kind` 必填且符合 Kind 格式。

#### Scenario: 渲染允许路由

- **WHEN** 输入提供合法的 `namespaces` 与 `kinds`。
- **THEN** 输出按 `namespaces`、`kinds` 顺序渲染，并保持 `kinds` 输入顺序。

#### Scenario: 路由选择限制非法

- **WHEN** `namespaces.from` 为 `Selector` 但缺少 `selector`，或 `kinds` 超过 8 项，或 RouteGroupKind 缺少 `kind`。
- **THEN** 渲染中断并报告对应字段错误。

### Requirement: ListenerFilters 与 ListenerFilter 过滤链

系统 MUST 将 `filters.requests` 作为可选 ListenerFilter 对象数组渲染，最多 16 项并 MUST 保持输入顺序。每个 ListenerFilter MUST 按 `type`、`externalAuth`、`extensionRef` 顺序渲染：`type` 必填且为枚举 `ExternalAuth` 或 `ExtensionRef`（输入不区分大小写并归一化）；`externalAuth` 与 `extensionRef` 互斥且唯一，当 `type` 为 `ExternalAuth` 时 MUST 提供 `externalAuth` 且 MUST 不提供 `extensionRef`，当 `type` 为 `ExtensionRef` 时 MUST 提供 `extensionRef` 且 MUST 不提供 `externalAuth`，其他组合 MUST 中断。

#### Scenario: ExternalAuth 过滤项

- **WHEN** `type` 为 `ExternalAuth` 且仅提供合法的 `externalAuth` 对象。
- **THEN** 输出 `type: ExternalAuth` 与 `externalAuth`，不输出 `extensionRef`。

#### Scenario: ExtensionRef 过滤项

- **WHEN** `type` 为 `ExtensionRef` 且仅提供合法的 `extensionRef` LocalObjectReference 对象。
- **THEN** 输出 `type: ExtensionRef` 与 `extensionRef`，不输出 `externalAuth`。

#### Scenario: 互斥字段冲突或 type 不对应

- **WHEN** 同时提供 `externalAuth` 与 `extensionRef`，或 `type` 为 `ExternalAuth` 却只提供 `extensionRef`（或相反）。
- **THEN** 渲染中断并报告互斥或缺失字段错误。

#### Scenario: 过滤链数量或顺序

- **WHEN** `requests` 超过 16 项。
- **THEN** 渲染中断；未超过 16 项时输出保持输入顺序。

### Requirement: HTTPExternalAuthFilter 与 LocalObjectReference 原生引用

系统 MUST 将 `externalAuth` 作为 HTTPExternalAuthFilter 原生对象渲染，按 `protocol`、`backendRef`、`grpc`、`http`、`forwardBody` 顺序输出：`protocol` 必填且为 `HTTP` 或 `GRPC`（输入不区分大小写并归一化）；`backendRef` 必填且为 BackendObjectReference 对象（`name` 必填，其余字段按官方约束校验，核心组 Service 必须指定 `port`，不接受 `weight`）；`grpc` 与 `http` 可选但互斥；`forwardBody` 可选且为对象。上述字段 MUST 只接受原生对象结构，字符串简写 MUST 被拒绝。`extensionRef` 为 LocalObjectReference 原生对象，按 `group`、`kind`、`name` 顺序渲染，三个字段均必填，`group` 允许显式空字符串。

#### Scenario: 原生 externalAuth 渲染

- **WHEN** `externalAuth` 提供原生 `protocol`、`backendRef`、`http` 或 `grpc` 对象。
- **THEN** 输出按官方字段顺序渲染，并校验 `grpc` 与 `http` 的互斥关系。

#### Scenario: externalAuth 使用字符串简写

- **WHEN** `externalAuth` 本身或其 `backendRef`、`grpc`、`http`、`forwardBody` 字段为字符串或标量简写。
- **THEN** 渲染中断并报告该字段必须为对象类型。

### Requirement: GatewayTLSConfig 与 FrontendTLSConfig

系统 MUST 将 `spec.tls` 作为可选 GatewayTLSConfig 对象，按 `backend`、`frontend` 顺序渲染。`backend` 为可选 GatewayBackendTLS 对象，按 `clientCertificateRef`（可选 SecretObjectReference）渲染。`frontend` 为可选 FrontendTLSConfig 对象，按 `default`、`perPort` 顺序渲染：`default` 必填且为 TLSConfig 对象；`perPort` 可选，最多 64 项 TLSPortConfig 对象，并保持输入顺序，其中 `port` 必填且为 1～65535 整数，`tls` 必填且为 TLSConfig 对象，且 `perPort` 中的 `port` MUST 唯一。TLSConfig MUST 按 `validation` 渲染，`validation` 为可选 FrontendTLSValidation 对象。允许 `default` 或 `tls` 为没有 `validation` 的空对象并输出 `{}`。

#### Scenario: 渲染完整 Gateway TLS 配置

- **WHEN** `tls` 提供合法的 `backend` 与 `frontend.default`、`frontend.perPort`。
- **THEN** 输出按 `backend`、`frontend` 以及 `default`、`perPort` 顺序渲染。

#### Scenario: perPort 重复端口或缺少必要字段

- **WHEN** `perPort` 中两个条目的 `port` 相同，或某条目缺少 `port` 或 `tls`，或 `frontend` 缺少 `default`。
- **THEN** 渲染中断并报告对应字段错误。

### Requirement: FrontendTLSValidation 与 ObjectReference

系统 MUST 将 `validation` 作为 FrontendTLSValidation 对象，按 `caCertificateRefs`、`mode` 顺序渲染。`caCertificateRefs` MUST 为 1～16 项的 ObjectReference 原生对象数组并保持输入顺序；ObjectReference MUST 按 `group`、`kind`、`name`、`namespace` 顺序渲染，其中 `group`、`kind`、`name` 必填（`group` 允许显式空字符串），`namespace` 可选并符合 Namespace 格式。`mode` 可选，为枚举 `AllowValidOnly` 或 `AllowInsecureFallback`（输入不区分大小写并归一化为官方拼写）。

#### Scenario: 渲染客户端证书校验

- **WHEN** `validation` 提供合法 `caCertificateRefs` 与 `mode`。
- **THEN** 输出按 `caCertificateRefs`、`mode` 顺序渲染，并校验每个 ObjectReference 的必填字段。

#### Scenario: 引用数量或类型非法

- **WHEN** `caCertificateRefs` 为空、超过 16 项、包含字符串简写，或 `mode` 不是允许的枚举值。
- **THEN** 渲染中断并报告对应字段错误。

### Requirement: Gateway 原生结构输入边界

系统 MUST 只接受原生 Gateway API 对象与数组结构；对 Gateway 资源中官方定义为对象或数组的字段，字符串、空白字符串、`null` 或其他非对应结构类型 MUST 中断渲染。系统 MUST 不提供任何字段的字符串简写或抽象输入格式。

#### Scenario: 对象字段收到字符串简写

- **WHEN** `listeners` 元素为字符串，或 `infrastructure`、`parametersRef`、`tls`、`allowedRoutes`、`selector`、`externalAuth`、`extensionRef`、`caCertificateRefs` 等对象字段为字符串。
- **THEN** 渲染中断并报告该字段期望对象或数组类型。

#### Scenario: 未定义字段被忽略

- **WHEN** 输入包含 Gateway API 字段表之外的额外键。
- **THEN** 模板不输出该键且不因该键中断渲染。

## 非目标

- 不处理 `status` 字段。
- 不提供任何字段的字符串简写或抽象输入格式。
- 不实现 Gateway 控制器的运行时行为、状态条件或异步 Listener 兼容性判定。
- 不修改其他 Gateway API 资源模板。
