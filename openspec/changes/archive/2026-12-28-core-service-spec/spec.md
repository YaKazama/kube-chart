---
updated_at: "2026-12-28T06:51:01Z"
---

# core-service-spec 规格

## Purpose

为 library Chart 提供 Kubernetes core/v1 ServiceSpec 及其嵌套结构（ServicePort、SessionAffinityConfig、ClientIPConfig）的渲染能力，补齐 `core.service` 已声明的 `core.serviceSpec` 依赖。

## ADDED Requirements

### Requirement: ServiceSpec 字段渲染

`core.serviceSpec` MUST 按 Kubernetes API Reference 的字段列出顺序渲染 ServiceSpec 字段，顺序为 allocateLoadBalancerNodePorts、clusterIP、clusterIPs、externalIPs、externalName、externalTrafficPolicy、healthCheckNodePort、internalTrafficPolicy、ipFamilies、ipFamilyPolicy、loadBalancerClass、loadBalancerIP、loadBalancerSourceRanges、ports、publishNotReadyAddresses、selector、sessionAffinity、sessionAffinityConfig、trafficDistribution、type。所有字段均为可选，未提供或为空的字段 MUST 不输出；全部字段不生效时 MUST 输出空内容。未定义的输入字段 MUST 静默忽略。boolean 字段显式 `false` MUST 输出。

#### Scenario: 按官方顺序渲染完整字段

- **WHEN** 提供包含 `type`、`ports`、`selector` 与 `sessionAffinity` 的 ServiceSpec
- **THEN** 输出顺序为 `ports`、`selector`、`sessionAffinity`、`type`

#### Scenario: 空输入

- **WHEN** 上下文为空 map
- **THEN** 输出空内容，不输出 `spec` 父键、`apiVersion` 或 `kind`

#### Scenario: 显式 false 的 boolean 字段

- **WHEN** `allocateLoadBalancerNodePorts` 为 `false`
- **THEN** 输出 `allocateLoadBalancerNodePorts: false`

### Requirement: ServiceSpec 字段校验

`core.serviceSpec` MUST 校验各字段类型与取值边界，枚举不区分大小写匹配并归一化为官方拼写，非法值 MUST 中断渲染：

- clusterIP：IPv4/IPv6 地址或 `None`（精确匹配 `None`）。
- clusterIPs：string array，元素为 IPv4/IPv6 地址或 `None`（精确匹配 `None`）。
- externalIPs：string array，元素为 IPv4/IPv6 地址。
- loadBalancerSourceRanges：string array，元素为 IPv4/IPv6 地址或 CIDR。
- externalName：小写 RFC-1123 主机名。
- externalTrafficPolicy、internalTrafficPolicy：`Cluster` 或 `Local`。
- healthCheckNodePort：1-65535。
- ipFamilies：string array，元素为 `IPv4` 或 `IPv6`。
- ipFamilyPolicy：`SingleStack`、`PreferDualStack` 或 `RequireDualStack`。
- loadBalancerClass：标签风格标识符，可带可选前缀。
- loadBalancerIP：IPv4/IPv6 地址。
- selector：string 键值对 map，值为 string。
- sessionAffinity：`ClientIP` 或 `None`。
- trafficDistribution：`PreferClose`、`PreferSameZone` 或 `PreferSameNode`。
- type：`ClusterIP`、`ExternalName`、`LoadBalancer` 或 `NodePort`。

#### Scenario: 枚举归一化

- **WHEN** `type` 为 `nodeport`、`sessionAffinity` 为 `clientip`
- **THEN** 输出 `type: "NodePort"` 与 `sessionAffinity: "ClientIP"`

#### Scenario: 枚举非法

- **WHEN** `type` 为 `Headless`
- **THEN** 渲染中断并给出合法取值列表

#### Scenario: 端口越界

- **WHEN** `healthCheckNodePort` 为 `70000`
- **THEN** 渲染中断并给出 1-65535 范围

### Requirement: ports 多类型输入

`ports` MUST 接受原生 ServicePort array 与 string array，元素可混排。每个元素 MUST 委托 `definitions.servicePort` 渲染；string 元素由 `definitions.servicePort` 按 `<port>[:nodePort][=targetPort][/protocol][@appProtocol][#name]` 全量匹配并输出与对应 map 相同的结果。数组缺失、为 `null` 或为空时不输出 `ports`。

#### Scenario: 原生 map 元素

- **WHEN** `ports` 为 `[(dict "port" 80)]`
- **THEN** 输出 `ports:` 与 `- port: 80`

#### Scenario: 字符串简写元素

- **WHEN** `ports` 为 `("80:30080=8080/tcp#http")`
- **THEN** 输出 `port: 80`、`nodePort: 30080`、`targetPort: 8080`、`protocol: "TCP"`、`name: "http"`

#### Scenario: 混排元素

- **WHEN** `ports` 同时包含 map 与 string 元素
- **THEN** 按输入顺序逐项渲染

### Requirement: ServicePort 字段渲染与校验

`definitions.servicePort` MUST 接收归一化后的 map，按 `appProtocol`、`name`、`nodePort`、`port`、`protocol`、`targetPort` 顺序渲染并输出 ServicePort 字段片段：

- `port` 必填，值为 1-65535，以 integer 输出。
- `nodePort` 可选，值为 1-65535，以 integer 输出。
- `targetPort` 可选，值为 1-65535 的 integer 或 IANA_SVC_NAME 端口名。
- `protocol` 可选，不区分大小写匹配 `TCP`、`UDP`、`SCTP`，归一化为官方拼写后输出。
- `appProtocol` 可选，按 Kubernetes label 语法校验，前缀不超过 253 字符。
- `name` 可选，按 DNS_LABEL 校验。

`ports` 的 string 格式 MUST 全量匹配且分隔符 `:`、`=`、`/`、`@`、`#` 两侧不允许空白；正则关键字不区分大小写；端口数字为 1-65535 且无前导零；不匹配时 MUST 中断并给出格式说明。

#### Scenario: targetPort 为端口名

- **WHEN** `ports` 为 `("80=http")`
- **THEN** 输出 `port: 80` 与 `targetPort: "http"`

#### Scenario: 大小写不敏感匹配

- **WHEN** `ports` 为 `("53/udp")`
- **THEN** 输出 `port: 53` 与 `protocol: "UDP"`

#### Scenario: 格式不匹配

- **WHEN** `ports` 元素为 `("80/icmp")`
- **THEN** 渲染中断并给出格式说明

#### Scenario: 字符串 port 越界

- **WHEN** `ports` 元素为 `("70000")`
- **THEN** 渲染中断并给出格式说明

#### Scenario: map port 越界

- **WHEN** map 元素的 `port` 为 `70000`
- **THEN** 渲染中断并给出 1-65535 范围

#### Scenario: 缺少 port

- **WHEN** map 元素缺少 `port`
- **THEN** 渲染中断

### Requirement: sessionAffinityConfig 与 clientIPConfig

`sessionAffinityConfig` MUST 接受原生 map 与整数简写（含纯数字 string），生成 `clientIP` 下的 `ClientIPConfig` 字段片段；其他标量或非 map/整数类型 MUST 中断。`definitions.clientIPConfig` MUST 接受 map 或标量，标量作为 `timeoutSeconds` 值；`timeoutSeconds` 可选，取值 1-86400，越界或非整数 MUST 中断。`definitions.sessionAffinityConfig` MUST 接受 map 或整数/纯数字 string，把标量包装为 `clientIP.timeoutSeconds` 后委托 `definitions.clientIPConfig`。

#### Scenario: 原生 map

- **WHEN** `sessionAffinityConfig` 为 `(dict "clientIP" (dict "timeoutSeconds" 10800))`
- **THEN** 输出 `clientIP:` 与 `timeoutSeconds: 10800`

#### Scenario: 整数简写

- **WHEN** `sessionAffinityConfig` 为 `10800` 或 `"10800"`
- **THEN** 输出与原生 map 相同的结果

#### Scenario: 非法输入类型

- **WHEN** `sessionAffinityConfig` 为 `true` 或数组
- **THEN** 渲染中断

#### Scenario: timeoutSeconds 越界

- **WHEN** `timeoutSeconds` 为 `0` 或 `86401`
- **THEN** 渲染中断并给出 1-86400 范围

#### Scenario: 缺少 clientIP 的 map

- **WHEN** `sessionAffinityConfig` 为空 map
- **THEN** 不输出 `sessionAffinityConfig`

## 非目标

- 不修改 `core.service` 与其他 Service 模板的既有行为。
- 不校验跨字段语义约束（如 `type` 与 `externalName` 的关联、多个 port 名称唯一性）。
- 不涉及 Service 以外的 core 资源模板。
