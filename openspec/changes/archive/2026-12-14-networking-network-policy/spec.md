---
updated_at: "2026-12-14T03:11:53Z"
---

# networking.networkPolicy 规格

## Purpose

为 library Chart 提供 `networking.networkPolicy` 能力：渲染 `networking.k8s.io/v1` 的 `NetworkPolicy` 及其 `spec`、`egress`、`ingress`、`port`、`peer`、`ipBlock` 结构，并支持原生 map 与字符串抽象两种输入形态。

## ADDED Requirements

### Requirement: 顶层 NetworkPolicy 资源

系统 MUST 渲染 `apiVersion: networking.k8s.io/v1`、`kind: NetworkPolicy` 与 `metadata`，并在 `NetworkPolicySpec` 有输出时渲染 `spec`。

#### Scenario: 最小输入

- **WHEN** 上下文只包含 `name` 与 `podSelector: {}`
- **THEN** 输出包含 `apiVersion`、`kind`、`metadata`
- **THEN** 不输出 `spec`、`status`
- **THEN** 不输出文档分隔符 `---`

#### Scenario: metadata 与 spec 透传

- **WHEN** 上下文包含 `labels`、`namespace` 等 `definitions.objectMeta` 支持的字段
- **THEN** `metadata` 由 `definitions.objectMeta` 渲染，本层不重新解释其字段
- **THEN** `spec` 只由 NetworkPolicySpec 字段构成，多余键被静默忽略

#### Scenario: 空 spec

- **WHEN** `podSelector` 缺失、为 `null` 或为空 map，且未提供 `egress`、`ingress`、`policyTypes`
- **THEN** 不输出 `spec` 键，渲染正常结束

### Requirement: NetworkPolicySpec 字段与顺序

系统 MUST 按 `egress`、`ingress`、`podSelector`、`policyTypes` 的官方顺序渲染 `NetworkPolicySpec`。

#### Scenario: 完整 spec

- **WHEN** 同时提供 `egress`、`ingress`、`podSelector` 与 `policyTypes`
- **THEN** 输出顺序为 `egress`、`ingress`、`podSelector`、`policyTypes`

#### Scenario: 可选字段省略

- **WHEN** `egress`、`ingress` 或 `policyTypes` 缺失、为 `null` 或解析后为空列表
- **THEN** 对应键不输出

#### Scenario: podSelector 省略

- **WHEN** `podSelector` 缺失、为 `null` 或为空 map
- **THEN** 不输出 `podSelector`

### Requirement: 规则与端口的字段顺序

系统 MUST 按官方字段顺序渲染 `NetworkPolicyEgressRule`、`NetworkPolicyIngressRule`、`NetworkPolicyPeer`、`NetworkPolicyPort` 与 `IPBlock`。

#### Scenario: egress 规则顺序

- **WHEN** 同时提供 `ports` 与 `to`
- **THEN** 输出顺序为 `ports`、`to`

#### Scenario: ingress 规则顺序

- **WHEN** 同时提供 `from` 与 `ports`
- **THEN** 输出顺序为 `from`、`ports`

#### Scenario: peer 顺序

- **WHEN** 同时提供 `namespaceSelector` 与 `podSelector`
- **THEN** 输出顺序为 `namespaceSelector`、`podSelector`

#### Scenario: 端口顺序

- **WHEN** 同时提供 `endPort`、`port` 与 `protocol`
- **THEN** 输出顺序为 `endPort`、`port`、`protocol`

#### Scenario: ipBlock 顺序

- **WHEN** 同时提供 `cidr` 与 `except`
- **THEN** 输出顺序为 `cidr`、`except`

### Requirement: podSelector 与 namespaceSelector

系统 MUST 将 `podSelector` 与 `namespaceSelector` 的值限定为 map，并把非空 map 委托 `definitions.labelSelector` 渲染；`NetworkPolicySpec.podSelector` 为空或缺失时省略，`NetworkPolicyPeer` 中的空 map selector 渲染为 `{}`。

#### Scenario: 空 spec selector

- **WHEN** `NetworkPolicySpec.podSelector` 的值为空 map
- **THEN** 不输出 `podSelector`

#### Scenario: 空 peer selector

- **WHEN** `NetworkPolicyPeer` 中 `namespaceSelector` 或 `podSelector` 的值为空 map
- **THEN** 输出 `{}`

#### Scenario: 非空 selector

- **WHEN** 值为含 `matchLabels` 或 `matchExpressions` 的 map
- **THEN** 该值委托 `definitions.labelSelector` 渲染，渲染失败时沿用其失败信息

#### Scenario: 非 map selector

- **WHEN** `podSelector` 或 `namespaceSelector` 的值是字符串、数字、布尔或数组
- **THEN** 渲染中断，失败信息包含对应字段名

### Requirement: policyTypes

系统 MUST 只接受 `Ingress` 与 `Egress` 作为 `policyTypes` 元素，大小写不敏感并归一化为官方拼写。

#### Scenario: 大小写归一化

- **WHEN** 输入 `policyTypes: ["ingress", "EGRESS"]`
- **THEN** 输出 `policyTypes` 为 `["Ingress", "Egress"]`

#### Scenario: 固定顺序与去重

- **WHEN** 输入 `policyTypes: ["Egress", "Ingress", "ingress"]`
- **THEN** 输出为 `["Ingress", "Egress"]`，重复项被去除

#### Scenario: 单元素拆分

- **WHEN** 输入 `policyTypes: ["Ingress, Egress"]`
- **THEN** 按逗号或空白拆分后输出两个元素

#### Scenario: 非法值

- **WHEN** 元素归一化后不是 `Ingress` 或 `Egress`
- **THEN** 渲染中断，失败信息包含字段名 `policyTypes` 与合法范围

#### Scenario: 空值省略

- **WHEN** `policyTypes` 缺失、为 `null` 或解析后为空列表
- **THEN** 不输出 `policyTypes`

### Requirement: 规则数组的输入形态判别

系统 MUST 按 `egress` / `ingress` 数组元素的真实类型选择解析方式：字符串元素按抽象行解析，map 元素按原生对象解析。

#### Scenario: 字符串元素

- **WHEN** 数组元素为字符串
- **THEN** 该元素按抽象行语法解析

#### Scenario: map 元素

- **WHEN** 数组元素为 map
- **THEN** 该元素按原生 `NetworkPolicyEgressRule` / `NetworkPolicyIngressRule` 解析，不再次尝试抽象行解析

#### Scenario: 其他类型元素

- **WHEN** 数组元素既不是字符串也不是 map
- **THEN** 渲染中断并给出实际类型

### Requirement: 抽象行语法

系统 MUST 把抽象行解析为 `<cidr> [except...] -> [ports...]` 形式，`->` 必须出现。

#### Scenario: 两侧齐全

- **WHEN** 输入 `10.0.0.0/8 -> 80/TCP, 443`
- **THEN** 生成 `to: [{ipBlock: {cidr: "10.0.0.0/8"}}]` 与 `ports: [{port: 80, protocol: "TCP"}, {port: 443}]`

#### Scenario: 仅 peer

- **WHEN** 输入 `10.0.0.0/8 ->`
- **THEN** 生成只含 `to` / `from` 的规则，不输出 `ports`

#### Scenario: 仅 ports

- **WHEN** 输入 `-> 53/UDP`
- **THEN** 生成只含 `ports` 的规则，不输出 `to` / `from`

#### Scenario: 两侧皆空

- **WHEN** 输入 `->` 或全空白
- **THEN** 该行被丢弃；若全部规则都被丢弃，则不输出 `egress` / `ingress`

#### Scenario: 首项为 cidr

- **WHEN** 左侧输入 `10.0.0.0/8 10.1.0.0/16`
- **THEN** 首项解释为 `cidr`，其余项解释为 `except`，不视为两个 peer

#### Scenario: 缺少箭头

- **WHEN** 字符串元素不含 `->`
- **THEN** 渲染中断

#### Scenario: 多条抽象行

- **WHEN** 数组包含多个字符串元素
- **THEN** 每个元素各生成一条规则，并作为整体去重

#### Scenario: 抽象行不表达 selector

- **WHEN** 需要表达 `namespaceSelector` 或 `podSelector`
- **THEN** 必须使用原生 map 元素，抽象行不提供对应语法

#### Scenario: 抽象行与等价原生 map 一致

- **WHEN** 抽象行 `10.0.0.0/8 -> 80/TCP` 与语义等价的原生 map 分别作为输入
- **THEN** 两者渲染出相同的规则结构

### Requirement: 抽象端口

系统 MUST 把抽象端口解析为 `[port-endPort][/protocol]`。

#### Scenario: 单端口

- **WHEN** 输入 `80`
- **THEN** 输出 `port: 80`
- **THEN** 不输出 `protocol`
- **THEN** 不输出 `endPort`

#### Scenario: 端口范围

- **WHEN** 输入 `80-90/UDP`
- **THEN** 输出 `port: 80`、`endPort: 90`、`protocol: "UDP"`

#### Scenario: 协议归一化

- **WHEN** 输入 `53/tcp`
- **THEN** 输出 `protocol: "TCP"`

#### Scenario: 非法协议

- **WHEN** 协议段归一化后不是 `TCP`、`UDP` 或 `SCTP`
- **THEN** 渲染中断并给出合法范围

#### Scenario: 非数字端口

- **WHEN** 端口段含非数字字符，例如 `http`
- **THEN** 渲染中断

#### Scenario: 端口越界

- **WHEN** `port` 或 `endPort` 不在 `1-65535`
- **THEN** 渲染中断

#### Scenario: 范围倒置

- **WHEN** `endPort < port`，例如 `90-80`
- **THEN** 渲染中断

#### Scenario: 等值范围

- **WHEN** 输入 `80-80`
- **THEN** 输出 `port: 80` 与 `endPort: 80`

#### Scenario: 多个端口

- **WHEN** 右侧为 `80/TCP 443 53/UDP`
- **THEN** 生成三个端口元素，按输入顺序输出

### Requirement: CIDR 校验

系统 MUST 校验 `ipBlock.cidr` 与 `except` 元素的 CIDR 形态，并拒绝裸 IP。

#### Scenario: IPv4 CIDR

- **WHEN** 输入 `10.0.0.0/8`
- **THEN** 校验通过

#### Scenario: IPv6 CIDR

- **WHEN** 输入 `2001:db8::/64`
- **THEN** 校验通过

#### Scenario: 裸 IP

- **WHEN** 输入 `10.0.0.1` 或 `2001:db8::1`（无 `/prefix`）
- **THEN** 渲染中断

#### Scenario: 前缀越界

- **WHEN** IPv4 前缀大于 32，或 IPv6 前缀大于 128
- **THEN** 渲染中断

#### Scenario: IPv6 zone 后缀

- **WHEN** CIDR 含 `%zone` 后缀
- **THEN** 渲染中断

#### Scenario: IPv4 except 越界

- **WHEN** `cidr: 10.0.0.0/8` 且 `except` 含 `192.168.0.0/16`
- **THEN** 渲染中断

#### Scenario: IPv4 except 合法

- **WHEN** `cidr: 10.0.0.0/8` 且 `except` 含 `10.1.0.0/16`
- **THEN** 校验通过

#### Scenario: IPv6 except 不校验归属

- **WHEN** `cidr: 2001:db8::/32` 且 `except` 含 `2001:db9::/48`
- **THEN** 本层不校验归属范围，交由 API server 判定

#### Scenario: 跨地址族 except

- **WHEN** `cidr` 为 IPv4 而某个 `except` 为 IPv6，或反之
- **THEN** 渲染中断，因为该 `except` 不可能落在 `cidr` 内

### Requirement: IPBlock

系统 MUST 按 `cidr`、`except` 顺序渲染 `IPBlock`，`cidr` 必填。

#### Scenario: 仅 cidr

- **WHEN** 输入 `{cidr: "10.0.0.0/8"}`
- **THEN** 输出只含 `cidr`

#### Scenario: 含 except

- **WHEN** `except` 为 `["10.1.0.0/16", "10.2.0.0/16"]`
- **THEN** 输出 `cidr` 后跟 `except` 列表

#### Scenario: 缺失 cidr

- **WHEN** `ipBlock` 不含 `cidr`
- **THEN** 渲染中断

#### Scenario: except 去重去空

- **WHEN** `except` 含重复项或空字符串
- **THEN** 输出中去重并去除空项；结果为空时省略 `except`

#### Scenario: except 单元素拆分

- **WHEN** `except` 为 `["10.1.0.0/16, 10.2.0.0/16"]`
- **THEN** 按逗号或空白拆分后输出两个元素

### Requirement: 原生规则空值

系统 MUST 拒绝语义为「允许全部」或「无约束」的空原生对象，避免静默反转策略语义。

#### Scenario: 空 peer 对象

- **WHEN** 原生 `to` / `from` 元素不含 `ipBlock`、`namespaceSelector` 与 `podSelector`
- **THEN** 渲染中断

#### Scenario: 空规则对象

- **WHEN** 原生规则元素不含 `ports` 与 `to` / `from`
- **THEN** 渲染中断

#### Scenario: 空端口对象

- **WHEN** 原生端口元素不含 `endPort`、`port` 与 `protocol`
- **THEN** 渲染中断

### Requirement: NetworkPolicyPeer

系统 MUST 按 `ipBlock`、`namespaceSelector`、`podSelector` 顺序渲染 `NetworkPolicyPeer`，且三者互斥。

#### Scenario: 仅 ipBlock

- **WHEN** 只提供 `ipBlock`
- **THEN** 输出只含 `ipBlock`

#### Scenario: namespaceSelector 与 podSelector 组合

- **WHEN** 同时提供 `namespaceSelector` 与 `podSelector`
- **THEN** 两者都输出，顺序为 `namespaceSelector`、`podSelector`

#### Scenario: ipBlock 与 selector 并存

- **WHEN** 同时提供 `ipBlock` 与任一 selector
- **THEN** 渲染中断

#### Scenario: 三者皆缺

- **WHEN** 原生 peer 不含任何字段
- **THEN** 渲染中断

### Requirement: 原生端口规则

系统 MUST 按 `endPort`、`port`、`protocol` 顺序渲染 `NetworkPolicyPort`。

#### Scenario: 数字端口

- **WHEN** 输入 `{port: 80}`
- **THEN** 输出 `port: 80`

#### Scenario: 数字字符串归一化

- **WHEN** 输入 `{port: "80"}`
- **THEN** 输出 `port: 80`（整数）

#### Scenario: 命名端口

- **WHEN** 输入 `{port: "http"}`
- **THEN** 输出 `port: "http"`

#### Scenario: 非法命名端口

- **WHEN** 命名端口不符合 IANA_SVC_NAME 或超过 15 字符
- **THEN** 渲染中断

#### Scenario: 端口范围

- **WHEN** 输入 `{port: 80, endPort: 90}`
- **THEN** 输出 `endPort: 90` 后跟 `port: 80`

#### Scenario: 范围倒置

- **WHEN** `endPort < port`
- **THEN** 渲染中断

#### Scenario: endPort 无 port

- **WHEN** 存在 `endPort` 而缺少 `port`
- **THEN** 渲染中断

#### Scenario: 命名端口加 endPort

- **WHEN** `port` 为命名端口且有 `endPort`
- **THEN** 渲染中断

#### Scenario: 协议归一化

- **WHEN** 输入 `{protocol: "udp"}`
- **THEN** 输出 `protocol: "UDP"`

#### Scenario: 非法协议

- **WHEN** `protocol` 归一化后不是 `TCP`、`UDP` 或 `SCTP`
- **THEN** 渲染中断并给出合法范围

#### Scenario: 仅协议

- **WHEN** 输入 `{protocol: "TCP"}`
- **THEN** 输出只含 `protocol`

### Requirement: 数组字段清洗

系统 MUST 对 `egress`、`ingress`、`policyTypes`、`ports`、`to`、`from`、`except` 去重去空。

#### Scenario: 去重

- **WHEN** 数组含完全相同的重复项
- **THEN** 输出只保留一个

#### Scenario: 去空

- **WHEN** 数组含空字符串或 `null`
- **THEN** 输出中不含这些项

#### Scenario: 规则级去重

- **WHEN** `egress` 含两条归一化后完全相同的规则
- **THEN** 输出只保留一条

#### Scenario: 全量去空后省略

- **WHEN** 某数组字段清洗后为空列表
- **THEN** 不输出该字段

## 非目标

- 不新增 `NetworkPolicy` 之外的 Kubernetes 资源。
- 不改变 `definitions.labelSelector`、`definitions.objectMeta`、`networking` 与 `definitions` 既有模板的现有行为，包括 `definitions.labelSelector` 的 `matchLabels` 必填语义。
- 不实现 IPv6 `except` 的归属范围校验。
- 不支持在原生 map 内混用抽象字符串。
- 不输出 `status`。
