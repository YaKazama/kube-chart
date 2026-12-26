---
updated_at: "2026-12-26T08:33:18Z"
---

# 修正 CiliumBGPClusterConfig bgpInstances peers 分隔符规格

## MODIFIED Requirements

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

抽象 string `bgpInstances[]` 元素 MUST 按完整字符串匹配 `<name>[:localPort][#localASN] peers (<peer>, ...)`：`name` 必填；`:localPort` 与 `#localASN` 依次可选并 MUST 应用相同整数范围；`peers (...)` 段 MUST 存在且 MUST 包含至少一个 peer 条目；`peers` 为固定界定词且与括号解析规则 MUST 保持不变。

`peers (...)` 括号内多元素分组的分隔符 MUST 为「空格或逗号」：空格与逗号 MUST 可混用、连续分隔符 MUST 折叠，且 MUST 允许括号内首尾空白。括号内每个 peer 条目 MUST 由不含空白与逗号的身份段、`->` 与不含空白与逗号的目标段组成；`->` MUST 与固定界定词 `peers` 一样作为整体语法，不参与实际取值，且其前后 MUST 允许任意数量空格。括号内除 peer 条目与空白或逗号分隔符外 MUST 不存在其他内容，否则 MUST 中断渲染。原有仅使用逗号分隔的输入 MUST 作为天然兼容子集继续被接受并产出与变更前一致的渲染结果。随附的 `CiliumBGPClusterConfig` 示例与说明 MUST 描述并使用与上述一致的空格或逗号分隔语义。

每个 peer 条目 MUST 遵循 peers 抽象 string 格式。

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

#### Scenario: peers 括号内空格或逗号分隔

- **WHEN** `bgpInstances` 抽象 string 的 `peers (...)` 分别使用空格分隔（`"peer-a -> DefaultGateway-ipv4 peer-b -> 192.168.1.1"`）、逗号分隔（`"peer-a -> DefaultGateway-ipv4, peer-b -> 192.168.1.1"`）以及空格与逗号混用分隔（`"peer-a -> DefaultGateway-ipv4,peer-b -> 192.168.1.1 peer-c -> Unnumbered-eth1"`）时
- **THEN** 输出分别包含对应的两个或三个 peer 元素，元素顺序与输入一致

#### Scenario: peers 括号内残留非法内容

- **WHEN** `peers (...)` 括号内除 peer 条目与空格或逗号分隔符外还存在其他内容（如 `"peer-a -> DefaultGateway-ipv4 peer-b"`）
- **THEN** 渲染中断并报告 peers 格式约束

#### Scenario: -> 作为整体不参与取值

- **WHEN** peer 条目写成 `peer-a -> DefaultGateway-ipv4`、`peer-a->DefaultGateway-ipv4` 或 `peer-a   ->   DefaultGateway-ipv4`（`->` 前后任意数量空格）
- **THEN** 输出中 `->` 不出现在 peer 的 `name`、`peerConfigRef.name`、`peerASN`、`peerAddress` 或 `autoDiscovery` 取值中，且该 peer 不被拆分为多个元素

#### Scenario: 原有逗号分隔输入兼容

- **WHEN** 输入沿用既有 `"peer-a -> DefaultGateway-ipv4, peer-b -> Unnumbered-eth1"` 写法
- **THEN** 渲染输出与变更前保持一致

#### Scenario: 样例与说明同步

- **WHEN** 用户查阅 `CiliumBGPClusterConfig` 示例与说明
- **THEN** 其中的 `peers (...)` 分隔符描述与示例体现空格或逗号分隔语义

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

## 非目标

- 不改变 `bgpInstances[].peers[]` 原生对象字段的结构与校验。
- 不改变 `CiliumBGPClusterConfig` 其他字段、其他 Cilium 资源或 `CiliumBGPPeer` 字段语义。
- 不扩大到其他模板中与 `->` 无关的小括号列表分隔符。
- 不修改 `examples/` 以外的用户文档或其他 Cilium 样例（除本变更明确涉及的相关示例外）。
