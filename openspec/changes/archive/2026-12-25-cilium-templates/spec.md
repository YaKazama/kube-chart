---
updated_at: "2026-12-24T16:21:12Z"
---

# Cilium LB-IPAM 模板支持规格

## Purpose

为 Helm library Chart 新增 Cilium LB-IPAM、L2 Announcement 与 BGP Control Plane v2 五个 CRD 资源模板，支持原生对象与抽象 string 两种输入形态，并在渲染前完成格式、范围、枚举与互斥校验。

## ADDED Requirements

### Requirement: 通用输入与校验

系统 MUST 接受原生对象格式与规格定义的抽象 string 格式，并在同一数组字段内允许逐元素混用两种形态。

系统 MUST 在渲染前对枚举值、布尔值、IP 地址、CIDR 与数值范围完成归一化或校验。枚举值与布尔值 MUST 不区分大小写匹配，并 MUST 按官方 schema 拼写归一化输出。

系统 MUST 将整数输入归一化为十进制整数输出；整数字段 MUST 接受原生整数以及去除首尾空白后仅由十进制数字组成的纯数字字符串。

系统 MUST 对越界值、非法枚举、非法 IP 地址、非法 CIDR、非法社区格式、类型不匹配与结构非法的输入中断渲染并给出明确失败信息；失败信息 MUST 指出失败字段、允许值或约束范围。

系统 MUST 不输出规格未定义的默认值，也不注入 API 默认值；显式设置的字段按归一化结果输出，未设置、`null` 或空字符串的 boolean 字段 MUST 省略，空集合字段 MUST 按未设置处理。

#### Scenario: 枚举与布尔值大小写归一化

- **WHEN** 输入使用任意大小写的枚举值（如 `no`、`defaultgateway`、`loadbalancerip`）或布尔值（如 `TRUE`、`False`）
- **THEN** 渲染输出使用官方 schema 拼写（如 `No`、`DefaultGateway`、`LoadBalancerIP`、`true`、`false`）

#### Scenario: 数组内混用原生对象与抽象 string

- **WHEN** 同一数组字段同时包含原生对象元素与抽象 string 元素
- **THEN** 每个元素按其自身形态独立归一化并输出，元素顺序保持不变

#### Scenario: 非法输入中断

- **WHEN** 输入包含非法枚举、越界整数、非法 IP 地址、非法 CIDR、非法社区格式、非法类型或无法匹配的抽象 string
- **THEN** 渲染中断且失败信息指出失败字段、允许值或约束范围

#### Scenario: 选择器委托边界

- **WHEN** 任一 `LabelSelector` 字段提供对象但缺少非空 `matchLabels`
- **THEN** 渲染中断并保留 `definitions.labelSelector` 的失败边界

### Requirement: 资源元数据与作用域

五个资源 MUST 均为 Cluster 作用域，并 MUST 通过 `definitions.objectMeta` 渲染 `metadata`；输出 MUST NOT 包含 `namespace` 字段，即使输入提供该字段。

`metadata` MUST 为必填项，名称 MUST 按 `definitions.objectMeta` 的现有契约解析并校验。所有资源 MUST NOT 输出 `status` 字段。

`definitions.objectMeta` 的 `namespace` 排除范围 MUST 包含 `CiliumLoadBalancerIPPool`、`CiliumL2AnnouncementPolicy`、`CiliumBGPClusterConfig`、`CiliumBGPPeerConfig` 与 `CiliumBGPAdvertisement`，其他既有资源身份的行为 MUST 保持不变。

#### Scenario: Cluster 作用域元数据

- **WHEN** 输入提供名称与 `namespace` 字段
- **THEN** 输出包含带解析后 `name` 的 `metadata`，不包含 `namespace` 与 `status`

#### Scenario: 名称缺失

- **WHEN** 输入缺少 `name`、`fullname` 与 `generateName`
- **THEN** 渲染中断并报告元数据名称缺失

#### Scenario: 既有资源身份不受影响

- **WHEN** 使用 `Service` 等既有资源身份调用 `definitions.objectMeta` 并传入 `namespace`
- **THEN** 其 `namespace` 输出行为与变更前一致

### Requirement: CiliumLoadBalancerIPPool

系统 MUST 提供 `CiliumLoadBalancerIPPool` 模板，固定输出 `apiVersion: cilium.io/v2` 与 `kind: CiliumLoadBalancerIPPool`，且 MUST NOT 输出 `v2alpha1` 版本。

`metadata` 与 `spec` MUST 为必填项且 MUST 非空。

`spec` MUST 支持以下字段：

- `allowFirstLastIPs` (string, 可选)：枚举 `Yes`、`No`，大小写不敏感归一化为官方值；未设置时省略。
- `blocks` (CiliumLoadBalancerIPPoolIPBlock array, 可选)：空集合按未设置处理；元素可为原生对象或抽象 string，可在同一数组内混用。
- `disabled` (boolean, 可选)：显式值归一化为小写 `true`/`false` 输出；未设置时省略。
- `serviceSelector` (LabelSelector, 可选)：委托 `definitions.labelSelector` 渲染。

原生对象 `blocks[]` 元素 MUST 支持 `cidr` (string, 可选，CIDR 格式校验)、`start` (string, 可选，IP 地址格式校验) 与 `stop` (string, 可选，IP 地址格式校验)；缺失或 `null` 的字段 MUST 省略。

抽象 string `blocks[]` 元素 MUST 按完整字符串匹配 `[cidr] [start] [stop]`：`cidr` 必填，`start` 与 `stop` 依次可选，字段间分隔符 MUST 为空格或逗号；解析出的各段 MUST 通过与原生对象相同的 CIDR/IP 校验，缺失的可选段 MUST 不输出。

#### Scenario: 最小渲染

- **WHEN** 输入 `name` 为 `example-pool` 且 `blocks` 为 `[{cidr: "192.168.2.0/24"}]`
- **THEN** 输出固定 `apiVersion: cilium.io/v2` 与 `kind: CiliumLoadBalancerIPPool`，`spec.blocks` 保留该 CIDR 块

#### Scenario: 原生完整字段

- **WHEN** 输入 `allowFirstLastIPs: "NO"`、`disabled: "False"`、含 `start`/`stop` 的多个 block 与完整 `serviceSelector`
- **THEN** 输出归一化为 `allowFirstLastIPs: "No"` 与 `disabled: false`，并保留全部 block 字段与 selector 字段

#### Scenario: blocks 抽象 string

- **WHEN** `blocks` 元素分别为 `"192.168.3.0/24 192.168.3.10 192.168.3.20"`、`"192.168.3.0/24, 192.168.3.10"` 与 `"192.168.3.0/24"`
- **THEN** 输出对应 `cidr` 与可选 `start`/`stop` 的对象元素，缺失的可选段不出现

#### Scenario: blocks 非法输入

- **WHEN** 抽象 string 缺少合法 `cidr`、包含超过 3 段，或 `cidr`/`start`/`stop` 不是合法 CIDR/IP，或数组元素不是对象与字符串
- **THEN** 渲染中断并指出对应 `blocks` 元素或 CIDR/IP 约束

#### Scenario: 非法枚举与范围校验

- **WHEN** `allowFirstLastIPs` 不属于 `Yes`/`No`（大小写不敏感）
- **THEN** 渲染中断并给出允许值范围

### Requirement: CiliumL2AnnouncementPolicy

系统 MUST 提供 `CiliumL2AnnouncementPolicy` 模板，固定输出 `apiVersion: cilium.io/v2alpha1` 与 `kind: CiliumL2AnnouncementPolicy`。

`metadata` MUST 为必填项，`spec` 可省略。

`spec` MUST 支持以下字段：

- `externalIPs` (boolean, 可选)：显式值归一化为小写输出；未设置时省略。
- `interfaces` (string array, 可选)：空集合按未设置处理；元素按原字符串输出。
- `loadBalancerIPs` (boolean, 可选)：显式值归一化为小写输出；未设置时省略。
- `nodeSelector` (LabelSelector, 可选)：委托 `definitions.labelSelector` 渲染。
- `serviceSelector` (LabelSelector, 可选)：委托 `definitions.labelSelector` 渲染。

#### Scenario: 最小渲染

- **WHEN** 输入 `name` 为 `example-l2-policy` 且 `loadBalancerIPs` 为 `true`
- **THEN** 输出固定 `apiVersion: cilium.io/v2alpha1` 与 `kind: CiliumL2AnnouncementPolicy`，并输出 `spec.loadBalancerIPs: true`

#### Scenario: 完整原生字段

- **WHEN** 输入包含 `externalIPs: "FALSE"`、`loadBalancerIPs: true`、`interfaces: ["^eth[0-9]+$"]`、`nodeSelector` 与 `serviceSelector`
- **THEN** 输出归一化为 `externalIPs: false`、`loadBalancerIPs: true`，并保留 `interfaces` 与两个 selector

#### Scenario: 省略 spec

- **WHEN** 输入仅提供 `metadata` 且不含 `spec` 字段
- **THEN** 输出仅包含 `apiVersion`、`kind` 与 `metadata`，不输出 `spec`

#### Scenario: 非法输入

- **WHEN** `interfaces` 不是 string 数组、布尔字段值非法或 selector 违反 `definitions.labelSelector` 契约
- **THEN** 渲染中断并指出失败字段、允许值或约束

### Requirement: CiliumBGPClusterConfig

系统 MUST 提供 `CiliumBGPClusterConfig` 模板，固定输出 `apiVersion: cilium.io/v2` 与 `kind: CiliumBGPClusterConfig`。

`metadata` 与 `spec` MUST 为必填项且 MUST 非空，`spec.bgpInstances` MUST 为必填数组且元素数量 MUST 位于 1–16。

`spec` MUST 支持以下字段：

- `nodeSelector` (LabelSelector, 可选)：委托 `definitions.labelSelector` 渲染。
- `bgpInstances` (array, 必填)：每个元素可为原生对象或抽象 string，可在同一数组内混用。

原生 `bgpInstances[]` 元素 MUST 支持以下字段：

- `name` (string, 必填)：长度 MUST 位于 1–255。
- `localASN` (integer, 可选)：范围 MUST 位于 1–4294967295。
- `localPort` (integer, 可选)：范围 MUST 位于 1–65535。
- `peers` (array, 可选)：空集合按未设置处理；元素可为原生对象或抽象 string，可在同一数组内混用。

抽象 string `bgpInstances[]` 元素 MUST 按完整字符串匹配 `<name>[:localPort][#localASN] peers (<peer>, ...)`：`name` 必填；`:localPort` 与 `#localASN` 依次可选并 MUST 应用相同整数范围；`peers (...)` 段 MUST 存在且 MUST 包含至少一个 peer 条目，条目之间 MUST 以逗号加至少一个空白字符分隔；每个 peer 条目 MUST 遵循 peers 抽象 string 格式。

原生 `peers[]` 元素 MUST 支持以下字段：

- `name` (string, 必填)：长度 MUST 位于 1–255。
- `peerASN` (integer, 可选)：范围 MUST 位于 0–4294967295。
- `peerAddress` (string, 可选)：MUST 为 IPv4 或 IPv6 地址，MUST 允许 IPv6 zone 后缀。
- `peerConfigRef` (object, 可选)：`name` (string, 必填) MUST 非空。
- `autoDiscovery` (object, 可选)：`mode` (string, 必填) MUST 为枚举 `DefaultGateway` 或 `Unnumbered`；`defaultGateway` (object, 可选) 的 `addressFamily` (string, 必填) MUST 为枚举 `ipv4` 或 `ipv6`；`unnumbered` (object, 可选) 的 `interface` (string, 必填) MUST 长度位于 1–255。

`peers[]` 元素的 `peerAddress` 与 `autoDiscovery` MUST 严格互斥且二选一：同时设置或同时缺失 MUST 中断渲染。

`autoDiscovery` MUST 满足 CEL 约束：`mode` 为 `DefaultGateway` 时必须设置 `defaultGateway` 且不得设置 `unnumbered`；`mode` 为 `Unnumbered` 时必须设置 `unnumbered` 且不得设置 `defaultGateway`；`defaultGateway` 与 `unnumbered` 同时设置或同时缺失 MUST 中断渲染。

抽象 string `peers[]` 元素 MUST 按完整字符串匹配 `<name>[@peerConfigRef.name][#peerASN] -> <target>`：`->` 为固定分隔符且前后允许任意数量空格；`name` 必填；`@peerConfigRef.name` 与 `#peerASN` 依次可选并 MUST 应用 peerASN 范围；`target` MUST 为 `peerAddress` 或 `autoDiscovery` 简写。

`autoDiscovery` 简写 MUST 为 `<mode>-<suffix>`：`mode` 大小写不敏感匹配 `DefaultGateway` 或 `Unnumbered` 并归一化为官方值；`DefaultGateway` 的后缀 MUST 为 `ipv4` 或 `ipv6`（大小写不敏感归一化）并映射到 `defaultGateway.addressFamily`；`Unnumbered` 的后缀 MUST 为长度 1–255 的接口名并映射到 `unnumbered.interface`；缺少 `-` 后缀、后缀非法或越界 MUST 中断渲染。未匹配 `autoDiscovery` mode 的 `target` MUST 按 `peerAddress` 校验 IPv4/IPv6。

#### Scenario: 最小渲染

- **WHEN** 输入 `bgpInstances` 为 `[{name: "instance-0", localASN: 64512, peers: [{name: "peer-0", peerAddress: "192.168.1.1"}]}]`
- **THEN** 输出固定 `apiVersion: cilium.io/v2` 与 `kind: CiliumBGPClusterConfig`，并输出对应实例与 peer 字段

#### Scenario: 原生完整配置

- **WHEN** 输入包含 `nodeSelector`、含 `localPort` 的实例，以及分别使用 `autoDiscovery: {mode: "DefaultGateway", defaultGateway: {addressFamily: "ipv4"}}` 与 `autoDiscovery: {mode: "Unnumbered", unnumbered: {interface: "eth1"}}` 的 peer
- **THEN** 输出保留全部原生字段与 `peerConfigRef` 引用

#### Scenario: bgpInstances 抽象 string

- **WHEN** `bgpInstances` 元素为 `"instance-0:179#64512 peers (peer-gateway@example-peer-config#64513 -> DefaultGateway-ipv4, peer-unnumbered#64514 -> Unnumbered-eth1)"`
- **THEN** 输出归一化实例 `name: instance-0`、`localPort: 179`、`localASN: 64512`，以及含 `peerConfigRef`、`peerASN` 与 `autoDiscovery` 结构的两个 peer

#### Scenario: peers 抽象 string 与大小写归一化

- **WHEN** `peers` 数组混用原生对象与 `"peer-0 -> 192.168.1.1"`、`"peer-1@example-peer-config#64513->defaultgateway-IPV6"`、`"peer-2#0 -> UNNUMBERED-eth-1.100"`
- **THEN** 输出中 `peer-1` 归一化为 `autoDiscovery.defaultGateway.addressFamily: ipv6` 与 `mode: DefaultGateway`，`peer-2` 归一化为 `mode: Unnumbered` 与 `unnumbered.interface: eth-1.100`，原生对象元素保持不变

#### Scenario: peerAddress 与 autoDiscovery 互斥

- **WHEN** 某 peer 同时设置或同时缺失 `peerAddress` 与 `autoDiscovery`
- **THEN** 渲染中断并报告对应 peer 字段路径

#### Scenario: autoDiscovery CEL 校验

- **WHEN** `autoDiscovery.mode` 为 `DefaultGateway` 但缺少 `defaultGateway`、为 `Unnumbered` 但缺少 `unnumbered`、同时设置 `defaultGateway` 与 `unnumbered`，或两个字段同时缺失
- **THEN** 渲染中断并报告互斥冲突

#### Scenario: autoDiscovery 简写缺少后缀

- **WHEN** peer 抽象 string 的目标为 `DefaultGateway` 或 `Unnumbered` 但缺少 `-` 后缀，或 `DefaultGateway` 后缀不是 `ipv4`/`ipv6`，或接口名长度超出 1–255
- **THEN** 渲染中断并报告 autoDiscovery 字段路径

#### Scenario: 范围、数量与格式校验

- **WHEN** `bgpInstances` 元素数量为 0 或超过 16，`name` 长度超出 1–255，`localASN`/`peerASN`/`localPort` 越界，`peerAddress` 不是合法 IPv4/IPv6，或数组元素不是对象与字符串
- **THEN** 渲染中断并指出失败字段、数值范围或格式约束

### Requirement: CiliumBGPPeerConfig

系统 MUST 提供 `CiliumBGPPeerConfig` 模板，固定输出 `apiVersion: cilium.io/v2` 与 `kind: CiliumBGPPeerConfig`。

`metadata` 与 `spec` MUST 为必填项且 MUST 非空。

`spec` MUST 支持以下字段：

- `authSecretRef` (string, 可选)：未设置时省略。
- `ebgpMultihop` (integer, 可选)：范围 MUST 位于 1–255。
- `families` (CiliumBGPFamilyWithAdverts array, 可选)：空集合按未设置处理。
- `gracefulRestart` (object, 可选)：`enabled` (boolean, 必填)；`restartTimeSeconds` (integer, 可选) 范围 MUST 位于 1–4095。
- `timers` (object, 可选)：`connectRetryTimeSeconds` (integer, 可选) 范围 MUST 位于 1–2147483647；`holdTimeSeconds` (integer, 可选) 范围 MUST 位于 3–65535；`keepAliveTimeSeconds` (integer, 可选) 范围 MUST 位于 1–65535。
- `transport` (object, 可选)：`peerPort` (integer, 可选) 范围 MUST 位于 1–65535；`sourceInterface` (string, 可选)。

`families[]` 元素 MUST 支持以下字段：

- `afi` (string, 必填)：枚举 `ipv4`、`ipv6`、`l2vpn`、`ls`、`opaque`。
- `safi` (string, 必填)：枚举 `unicast`、`multicast`、`mpls_label`、`encapsulation`、`vpls`、`evpn`、`ls`、`sr_policy`、`mup`、`mpls_vpn`、`mpls_vpn_multicast`、`route_target_constraints`、`flowspec_unicast`、`flowspec_vpn`、`key_value`。
- `advertisements` (LabelSelector, 可选)：委托 `definitions.labelSelector` 渲染。

`timers` MUST 满足 CEL 约束 `keepAliveTimeSeconds <= holdTimeSeconds`：未设置的字段 MUST 按 API 默认值（`holdTimeSeconds` 默认 `90`，`keepAliveTimeSeconds` 默认 `30`）参与有效值比较且 MUST NOT 注入输出；违反时 MUST 中断渲染。

#### Scenario: 最小渲染

- **WHEN** 输入 `name` 为 `example-peer-config` 且 `timers` 为 `{holdTimeSeconds: 90, keepAliveTimeSeconds: 30}`
- **THEN** 输出固定 `apiVersion: cilium.io/v2` 与 `kind: CiliumBGPPeerConfig`，并输出对应 timers 字段

#### Scenario: 完整原生字段

- **WHEN** 输入包含 `authSecretRef`、`ebgpMultihop`、两个 `families`（首个含 `advertisements` selector）、`gracefulRestart`、`timers` 与 `transport`
- **THEN** 输出保留所有显式字段，`afi`/`safi` 使用官方小写拼写，`enabled: true` 正常输出

#### Scenario: 枚举与范围校验

- **WHEN** `afi` 或 `safi` 不在允许枚举内，或 `ebgpMultihop`、`restartTimeSeconds`、`connectRetryTimeSeconds`、`holdTimeSeconds`、`keepAliveTimeSeconds`、`peerPort` 越界
- **THEN** 渲染中断并指出允许范围或失败约束

#### Scenario: timers CEL 校验

- **WHEN** `keepAliveTimeSeconds` 大于 `holdTimeSeconds`（含仅设置 `holdTimeSeconds: 20` 且 `keepAliveTimeSeconds` 采用默认 `30` 的有效值场景）
- **THEN** 渲染中断并报告 timers 约束冲突，且输出不注入未设置的默认字段

#### Scenario: 必填与类型校验

- **WHEN** `gracefulRestart` 存在但缺少 `enabled`，或 `families`/`timers`/`transport` 字段类型非法
- **THEN** 渲染中断并报告对应字段路径

### Requirement: CiliumBGPAdvertisement

系统 MUST 提供 `CiliumBGPAdvertisement` 模板，固定输出 `apiVersion: cilium.io/v2` 与 `kind: CiliumBGPAdvertisement`。

`metadata` 与 `spec` MUST 为必填项且 MUST 非空，`spec.advertisements` MUST 为必填且非空数组。

`spec.advertisements[]` 元素 MUST 支持以下字段：

- `advertisementType` (string, 必填)：枚举 `PodCIDR`、`CiliumPodIPPool`、`Service`、`Interface`。
- `attributes` (object, 可选)：`communities` (object, 可选) 与 `localPreference` (integer, 可选，无范围限制)。
- `interface` (object, 可选)：`name` (string, 必填) MUST 非空。
- `selector` (LabelSelector, 可选)：委托 `definitions.labelSelector` 渲染。
- `service` (object, 可选)：`addresses` (string array, 必填，minItems 1，元素枚举 `LoadBalancerIP`、`ClusterIP`、`ExternalIP`)；`aggregationLengthIPv4` (integer, 可选) 范围 MUST 位于 0–31；`aggregationLengthIPv6` (integer, 可选) 范围 MUST 位于 0–127。

`attributes.communities` MUST 支持以下可选 string array 字段，空集合按未设置处理：

- `large`：元素 MUST 为三段冒号分隔的无符号十进制数，每段范围 MUST 位于 0–4294967295。
- `standard`：元素 MUST 为单段无符号十进制数（范围 0–4294967295）或两段冒号分隔的无符号十进制数（每段范围 0–65535）。
- `wellKnown`：元素 MUST 为枚举 `internet`、`planned-shut`、`accept-own`、`route-filter-translated-v4`、`route-filter-v4`、`route-filter-translated-v6`、`route-filter-v6`、`llgr-stale`、`no-llgr`、`blackhole`、`no-export`、`no-advertise`、`no-export-subconfed`、`no-peer`。

`spec.advertisements[]` MUST 满足以下 CEL 互斥约束：

- `advertisementType` 为 `Service` 时必须设置 `service`，非 `Service` 时不得设置 `service`。
- `advertisementType` 为 `Interface` 时必须设置 `interface`，非 `Interface` 时不得设置 `interface`。
- `advertisementType` 为 `PodCIDR` 时不得设置 `selector`。

#### Scenario: 最小渲染

- **WHEN** 输入 `spec.advertisements` 为 `[{advertisementType: "PodCIDR"}]`
- **THEN** 输出固定 `apiVersion: cilium.io/v2` 与 `kind: CiliumBGPAdvertisement`，并输出 `PodCIDR` 条目

#### Scenario: 完整原生字段

- **WHEN** 输入包含带 `attributes`（`localPreference`、`standard`、`large`、`wellKnown`）的 `PodCIDR`、带 `service` 与 `selector` 的 `Service`，以及带 `interface` 的 `Interface` 条目
- **THEN** 输出保留全部显式字段，`wellKnown` 与 `addresses` 使用官方拼写

#### Scenario: 枚举大小写归一化

- **WHEN** `advertisementType` 为 `service`、`addresses` 为 `[loadbalancerip]` 或 `wellKnown` 为 `[NO-EXPORT]`
- **THEN** 输出归一化为 `Service`、`LoadBalancerIP` 与 `no-export`

#### Scenario: CEL 互斥校验

- **WHEN** `Service` 条目缺少 `service`、非 `Service` 条目设置 `service`、`Interface` 条目缺少 `interface`、非 `Interface` 条目设置 `interface`，或 `PodCIDR` 条目设置 `selector`
- **THEN** 渲染中断并报告对应 `advertisements` 条目字段路径

#### Scenario: 范围与社区格式校验

- **WHEN** `addresses` 为空或包含非法枚举，`aggregationLengthIPv4`/`aggregationLengthIPv6` 越界，`large` 不满足三段格式或每段越界，`standard` 不满足单段或双段格式与范围，或 `wellKnown` 不是合法枚举
- **THEN** 渲染中断并指出失败字段、允许范围或社区格式约束

#### Scenario: 必填与类型校验

- **WHEN** `spec.advertisements` 缺失或为空数组，条目缺少 `advertisementType`，`attributes`/`service`/`interface` 结构类型非法
- **THEN** 渲染中断并报告对应字段路径

## 非目标

- `tmp-draft.md` 五个资源之外的 Cilium CRD 资源。
- `CiliumLoadBalancerIPPool` 的 deprecated `v2alpha1` 版本。
- `status` 子资源与只读字段输出。
- API 默认值注入。
