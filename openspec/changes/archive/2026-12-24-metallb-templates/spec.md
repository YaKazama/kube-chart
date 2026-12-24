---
updated_at: "2026-12-24T11:16:48Z"
---

# MetalLB 模板支持规格

## Purpose

为 Helm library Chart 提供 MetalLB 六个 CRD 资源（`IPAddressPool`、`L2Advertisement`、`BGPAdvertisement`、`BGPPeer`、`BFDProfile`、`Community`）的渲染能力，并提供扩展项目文档参考入口。

## ADDED Requirements

### Requirement: MetalLB 资源通用渲染

系统 MUST 提供 `metallb.pools.ipAddressPool`、`metallb.l2.l2Advertisement`、`metallb.bgp.bgpAdvertisement`、`metallb.bgp.bgpPeer`、`metallb.bgp.bfdProfile`、`metallb.bgp.community` 顶层命名模板，并在模板内固定输出对应 `apiVersion` 与 `kind`。每个资源模板 MUST 将 `metadata` 委托 `definitions.objectMeta`，且 `_kind` 设为资源 kind。资源输出 MUST NOT 包含 `status`，规格未定义的输入字段 MUST 静默忽略。可选集合字段缺失、`null` 或为空时 MUST 省略；可选 `spec` 为空时 MUST 省略 `spec`（`IPAddressPool` 与 `BGPPeer` 因必填字段恒非空）。

#### Scenario: metadata 委托渲染

- **WHEN** 输入 `metadata.name: example`
- **THEN** 输出包含 `metadata` 且 `name` 为 `example`

#### Scenario: metadata 缺少名称中断

- **WHEN** 输入 `metadata` 缺少 `name` 与 `fullname`
- **THEN** 渲染中断并报告 `name` 缺失

#### Scenario: status 与未知字段忽略

- **WHEN** 输入包含 `status` 与未定义字段
- **THEN** 输出不包含 `status` 与未定义字段

### Requirement: IPAddressPool 资源渲染

`metallb.pools.ipAddressPool` MUST 固定输出 `apiVersion: metallb.io/v1beta1` 与 `kind: IPAddressPool`，并始终输出 `spec`，其字段渲染委托 `metallb.pools.ipAddressPoolSpec`。`spec.addresses` MUST 为必填的非空 `string array`，缺失、`null` 或空集合 MUST 中断。`spec.autoAssign`（默认 `true`）与 `spec.avoidBuggyIPs`（默认 `false`）MUST 为可选 `boolean`，显式 `false` MUST 输出。`spec.serviceAllocation` MUST 为可选对象，委托 `metallb.definitions.serviceAllocation`。

#### Scenario: 最小池渲染

- **WHEN** 输入 `spec.addresses: ["192.168.2.0/24"]`
- **THEN** 输出 `spec.addresses` 含 `192.168.2.0/24`，不输出未提供的 `autoAssign`、`avoidBuggyIPs`、`serviceAllocation`

#### Scenario: addresses 缺失或为空中断

- **WHEN** `spec.addresses` 缺失、为 `null` 或为空数组
- **THEN** 渲染中断并报告必填字段缺失或为空

#### Scenario: 显式 false 输出

- **WHEN** 输入 `spec.autoAssign: false` 与 `spec.avoidBuggyIPs: false`
- **THEN** 输出同时包含 `autoAssign: false` 与 `avoidBuggyIPs: false`

#### Scenario: serviceAllocation 渲染

- **WHEN** 输入 `spec.serviceAllocation` 包含 `priority`、`namespaces`、`namespaceSelectors` 与 `serviceSelectors`
- **THEN** 输出对应字段，选择器按 `LabelSelector` 渲染

### Requirement: ServiceAllocation 结构渲染

`metallb.definitions.serviceAllocation` MUST 输出 `priority`（integer，可选，无业务范围限制）、`namespaces`（string array，可选）、`namespaceSelectors` 与 `serviceSelectors`（LabelSelector array，可选）。选择器 MUST 委托 `definitions.labelSelector`；可选集合为空时 MUST 省略。

#### Scenario: 选择器与命名空间渲染

- **WHEN** 输入 `namespaces: ["default"]` 与 `serviceSelectors: [{matchLabels: {app: web}}]`
- **THEN** 输出 `namespaces` 与 `serviceSelectors` 对应内容

#### Scenario: 可选集合为空省略

- **WHEN** 输入 `namespaces: []` 与 `serviceSelectors: []`
- **THEN** 输出不包含这两个字段

### Requirement: L2Advertisement 资源渲染

`metallb.l2.l2Advertisement` MUST 固定输出 `apiVersion: metallb.io/v1beta1` 与 `kind: L2Advertisement`，`spec` 可选，字段渲染委托 `metallb.l2.l2AdvertisementSpec`。`spec` MUST 支持 `ipAddressPools`、`interfaces`（string array）、`ipAddressPoolSelectors`、`nodeSelectors`、`serviceSelectors`（LabelSelector array）与 `preferredNodeSelectors`（`PreferredNodeSelector array`），全部可选。`preferredNodeSelectors` 每项 MUST 委托 `metallb.definitions.preferredNodeSelector`。

#### Scenario: 完整 L2 通告渲染

- **WHEN** 输入 `ipAddressPools`、`interfaces`、`nodeSelectors` 与 `preferredNodeSelectors`
- **THEN** 输出包含对应字段，`preferredNodeSelectors` 项包含 `preference` 与 `weight`

#### Scenario: 空 spec 省略

- **WHEN** 输入仅含 `metadata`
- **THEN** 输出不包含 `spec`

### Requirement: PreferredNodeSelector 结构渲染

`metallb.definitions.preferredNodeSelector` MUST 渲染 `preference`（LabelSelector，必填）与 `weight`（integer，必填，闭区间 `1-100`）。`preference` MUST 委托 `definitions.labelSelector`；缺少任一项或 `weight` 超出范围 MUST 中断。

#### Scenario: 合法权重渲染

- **WHEN** 输入 `preference.matchLabels: {tier: worker}` 与 `weight: 100`
- **THEN** 输出 `preference` 与 `weight: 100`

#### Scenario: 权重越界中断

- **WHEN** 输入 `weight: 0` 或 `weight: 101`
- **THEN** 渲染中断并报告范围错误

#### Scenario: 缺少 preference 或 weight 中断

- **WHEN** 项缺少 `preference` 或缺少 `weight`
- **THEN** 渲染中断并报告必填字段缺失

### Requirement: BGPAdvertisement 资源渲染

`metallb.bgp.bgpAdvertisement` MUST 固定输出 `apiVersion: metallb.io/v1beta1` 与 `kind: BGPAdvertisement`，`spec` 可选，字段渲染委托 `metallb.bgp.bgpAdvertisementSpec`。`spec` MUST 支持以下可选字段：`aggregationLength`（integer，最小 `1`，默认 `32`）、`aggregationLengthV6`（integer，默认 `128`）、`localPref`（integer）、`asPathPrepend`（integer，闭区间 `1-10`）、`communities`、`ipAddressPools`、`peers`（string array）、`ipAddressPoolSelectors`、`nodeSelectors`、`serviceSelectors`（LabelSelector array）。模板 MUST NOT 注入默认值。`serviceSelectors` 非空时，若显式提供 `aggregationLength` 不为 `32` 或显式提供 `aggregationLengthV6` 不为 `128`，MUST 中断。

#### Scenario: 通告字段渲染

- **WHEN** 输入 `aggregationLength: 24`、`asPathPrepend: 1` 与 `communities: ["1234:1234"]`
- **THEN** 输出对应字段值

#### Scenario: 范围越界中断

- **WHEN** 输入 `aggregationLength: 0`、`asPathPrepend: 0` 或 `asPathPrepend: 11`
- **THEN** 渲染中断并报告范围错误

#### Scenario: 与 serviceSelectors 互斥中断

- **WHEN** `serviceSelectors` 非空且 `aggregationLength` 为 `24` 或 `aggregationLengthV6` 为 `120`
- **THEN** 渲染中断并报告互斥约束

#### Scenario: serviceSelectors 与默认聚合长度共存

- **WHEN** `serviceSelectors` 非空且 `aggregationLength` 为 `32`、`aggregationLengthV6` 为 `128` 或未提供
- **THEN** 渲染成功

### Requirement: BGPPeer 资源渲染

`metallb.bgp.bgpPeer` MUST 固定输出 `apiVersion: metallb.io/v1beta2` 与 `kind: BGPPeer`，`spec` 可选，字段渲染委托 `metallb.bgp.bgpPeerSpec`。`spec.myASN` MUST 为必填 integer，闭区间 `0-4294967295`。`peerASN`（integer，`0-4294967295`）与 `dynamicASN`（枚举 `internal`、`external`）MUST 互斥且恰好指定其一。`peerAddress`（string）与 `interface`（string）MUST 互斥且恰好指定其一。其余可选字段：`localASN`（integer，`1-4294967295`）、`sourceAddress`、`routerID`、`password`、`bfdProfile`、`vrf`（string）、`peerPort`（integer，`1-16384`，默认 `179`）、`holdTime`、`keepaliveTime`（Duration）、`connectTime`（Duration，闭区间 `1s-65535s` 且为整数秒）、`nodeSelectors`（LabelSelector array）、`passwordSecret`（SecretReference，委托 `definitions.secretReference`）、`enableGracefulRestart`、`ebgpMultiHop`、`disableMP`、`dualStackAddressFamily`（boolean）。模板 MUST NOT 注入默认值；显式 `false` 的 boolean MUST 输出。

#### Scenario: 完整 BGP 对等体渲染

- **WHEN** 输入 `myASN: 64500`、`peerASN: 64501`、`peerAddress: 192.168.1.1` 与 `peerPort: 179`
- **THEN** 输出对应字段且 `apiVersion` 为 `metallb.io/v1beta2`

#### Scenario: myASN 缺失或越界中断

- **WHEN** `myASN` 缺失、为 `-1` 或为 `4294967296`
- **THEN** 渲染中断

#### Scenario: ASN 二选一冲突中断

- **WHEN** 同时提供 `peerASN` 与 `dynamicASN`，或两者均未提供
- **THEN** 渲染中断并报告互斥或必填缺失

#### Scenario: 对等地址二选一冲突中断

- **WHEN** 同时提供 `peerAddress` 与 `interface`，或两者均未提供
- **THEN** 渲染中断并报告互斥或必填缺失

#### Scenario: dynamicASN 枚举归一化与非法值中断

- **WHEN** 输入 `dynamicASN: INTERNAL` 或 `dynamicASN: bogus`
- **THEN** `INTERNAL` 归一化为 `internal` 输出；`bogus` 中断并报告合法取值

#### Scenario: 端口与 localASN 范围

- **WHEN** `peerPort` 为 `0` 或 `16385`，或 `localASN` 为 `0`
- **THEN** 渲染中断并报告范围错误

#### Scenario: connectTime 范围与整数秒

- **WHEN** `connectTime: 65535s`、`connectTime: 0s` 或 `connectTime: 1500ms`
- **THEN** `65535s` 输出成功；`0s` 与 `1500ms` 中断

#### Scenario: passwordSecret 委托 SecretReference

- **WHEN** 输入 `passwordSecret.name: bgp-auth` 与 `passwordSecret.namespace: metallb-system`
- **THEN** 输出对应 `name` 与 `namespace`

#### Scenario: 显式 false 输出

- **WHEN** 输入 `enableGracefulRestart: false` 与 `disableMP: false`
- **THEN** 输出包含这两个字段且值为 `false`

### Requirement: BFDProfile 资源渲染

`metallb.bgp.bfdProfile` MUST 固定输出 `apiVersion: metallb.io/v1beta1` 与 `kind: BFDProfile`，`spec` 可选，字段渲染委托 `metallb.bgp.bfdProfileSpec`。`spec` MUST 支持可选字段：`receiveInterval`、`transmitInterval`、`echoInterval`（integer，闭区间 `10-60000`，单位 ms）、`detectMultiplier`（integer，`2-255`）、`minimumTtl`（integer，`1-254`）、`echoMode`、`passiveMode`（boolean）。模板 MUST NOT 注入默认值。

#### Scenario: BFD 参数渲染

- **WHEN** 输入 `receiveInterval: 300`、`detectMultiplier: 3` 与 `echoMode: false`
- **THEN** 输出对应字段，`echoMode` 为 `false`

#### Scenario: 范围越界中断

- **WHEN** `receiveInterval`、`transmitInterval` 或 `echoInterval` 为 `9` 或 `60001`，`detectMultiplier` 为 `1` 或 `256`，`minimumTtl` 为 `0` 或 `255`
- **THEN** 渲染中断并报告范围错误

### Requirement: Community 资源渲染

`metallb.bgp.community` MUST 固定输出 `apiVersion: metallb.io/v1beta1` 与 `kind: Community`，`spec` 可选，字段渲染委托 `metallb.bgp.communitySpec`。`spec.communities` MUST 为可选 `CommunityAlias array`，每项委托 `metallb.definitions.communityAlias`。

#### Scenario: 团体别名渲染

- **WHEN** 输入 `communities: [{name: my-community, value: "1234:1234"}]`
- **THEN** 输出对应 `name` 与 `value`

#### Scenario: 空 communities 省略

- **WHEN** 输入 `communities: []`
- **THEN** 输出不包含 `communities`

### Requirement: CommunityAlias 结构渲染

`metallb.definitions.communityAlias` MUST 输出 `name`（string，可选）与 `value`（string，可选），值为空时 MUST 省略对应字段。

#### Scenario: 部分字段渲染

- **WHEN** 输入仅含 `name: my-community`
- **THEN** 输出仅包含 `name`

### Requirement: 扩展项目文档参考

`templates/extensions/README.md` MUST 包含 MetalLB 项目条目与 API 参考链接 `https://metallb.universe.tf/apis/`。

#### Scenario: 文档条目存在

- **WHEN** 读取 `templates/extensions/README.md`
- **THEN** 可找到 MetalLB 小节与 `https://metallb.universe.tf/apis/`

## 非目标

- `ConfigurationState`、`ServiceBGPStatus`、`ServiceL2Status` 等状态类资源不在本次范围。
- `BGPPeer` 的 `metallb.io/v1beta1` 版本不在本次范围。
- 不实现 CRD schema 之外的 MetalLB webhook 业务校验（如地址段格式、community 值格式、BFD 多跳语义）。
- 不输出或计算 `status`。
