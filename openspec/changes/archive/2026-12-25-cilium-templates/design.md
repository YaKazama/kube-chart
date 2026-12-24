# Cilium LB-IPAM 模板支持设计

## 技术目标

- capability：`extensions/cilium`
- artifact-type：`Helm library Chart 模板`
- target：`templates/extensions/cilium/`

## 设计决策

### Decision: 模板布局与定义名称

- requirements：`通用输入与校验`、`资源元数据与作用域`；规则：`openspec/rules/helm-layout.md`、`openspec/rules/helm-layout/extensions.md`
- choice：资源与 Spec 放 `Pools`/`L2`/`BGP`，define 为 `cilium.<结构名lowerCamel>`；嵌套结构统一放 `Definitions/`，define 为 `cilium.definitions.<结构名lowerCamel>`。
- rationale：遵循扩展项目目录归属，`Definitions` 集中承载嵌套结构，避免与资源 define 冲突。

### Decision: CiliumLoadBalancerIPPool 模板

- requirements：`CiliumLoadBalancerIPPool`
- choice：资源与 Spec 在 `Pools/`；`CiliumLoadBalancerIPPoolIPBlock` 在 `Definitions/`，define 为 `cilium.definitions.loadBalancerIPPoolIPBlock`，解析 blocks 原生对象与抽象 string 并复用 CIDR/IP 校验；`serviceSelector` 委托 `definitions.labelSelector`。
- rationale：资源、Spec 与块结构分文件闭环；公共类型复用既有定义。

### Decision: CiliumL2AnnouncementPolicy 模板

- requirements：`CiliumL2AnnouncementPolicy`
- choice：`_CiliumL2AnnouncementPolicy.tpl` 渲染资源头、metadata 与可选 spec 委托；`_CiliumL2AnnouncementPolicySpec.tpl` 渲染 spec 字段，两个 selector 委托 `definitions.labelSelector`。
- rationale：无嵌套结构，资源与 Spec 分文件闭合字段职责。

### Decision: CiliumBGPClusterConfig 模板

- requirements：`CiliumBGPClusterConfig`
- choice：资源与 Spec 在 `BGP/`；`CiliumBGPInstance`、`CiliumBGPPeer`、`BGPAutoDiscovery`、`DefaultGateway`、`BGPUnnumbered` 与 `PeerConfigReference` 在 `Definitions/`，define 为 `cilium.definitions.*`；简写解析、互斥与 CEL 由对应结构模板拥有。
- rationale：每个结构独立拥有字段、简写与互斥边界，消费者只做委托。

### Decision: CiliumBGPPeerConfig 模板

- requirements：`CiliumBGPPeerConfig`
- choice：资源与 Spec 在 `BGP/`；`CiliumBGPFamilyWithAdverts`、`CiliumBGPNeighborGracefulRestart`、`CiliumBGPTimers` 与 `CiliumBGPTransport` 在 `Definitions/`，define 为 `cilium.definitions.*`；timers 以 API 默认值比较有效值，不注入默认字段。
- rationale：嵌套结构各自闭合；有效值比较与 API 默认后的 CEL 判定一致。

### Decision: CiliumBGPAdvertisement 模板

- requirements：`CiliumBGPAdvertisement`
- choice：资源与 Spec 在 `BGP/`；`BGPAdvertisement`、`BGPAttributes`、`BGPCommunities`、`BGPServiceOptions` 与 `BGPInterfaceOptions` 在 `Definitions/`，define 为 `cilium.definitions.*`；`advertisementType` 互斥在条目模板校验，社区格式在 `BGPCommunities` 模板校验。
- rationale：互斥条件归条目拥有者，社区格式校验归社区结构拥有者。

### Decision: 枚举、布尔与整数归一化

- requirements：`通用输入与校验`
- choice：枚举先经 `base.string.normalize` 与 `base.string.enum` 归一化，再由 `base.field` 允许值列表终检；布尔经 `base.scalar.bool`；整数经 `base.scalar.int`，数值范围委托 `base.int.range` 与 `base.port`，`localPreference` 经 `base.scalar` 与 `base.signedInt`。
- rationale：符合类型稳定与枚举归一化规则，范围复用既有校验能力。

### Decision: 数组元素形态分派

- requirements：`通用输入与校验`
- choice：数组经 `fromYamlArray` 恢复并排除解析错误后遍历；原始元素按 `kindIs map`/`kindIs string` 分支，原生 map 走字段读取，string 交给拥有该结构的模板解析，其他类型立即失败；空集合按未设置省略。
- rationale：规格允许同一数组混用两种形态，分支只针对未经恢复的原始元素。

### Decision: 抽象 string 正则常量与解析归属

- requirements：`通用输入与校验`；规则：`openspec/rules/helm-regex.md`
- choice：在 `base.env` 新增 `CILIUM` 常量子树，按 `LB_IP_POOL` 与 `BGP` 分组；简写解析由拥有该结构的子模板执行，完整匹配使用 `^`/`$` 锚定，可选捕获为空按规格视为未设置。
- rationale：正则常量集中管理，调用层与结构所有权一致。

### Decision: IP 与 CIDR 校验复用

- requirements：`通用输入与校验`
- choice：CIDR 委托 `base.net.cidr` 校验并归一化前缀；单个 IP 复用 `base.env` 的 `NET.IPV4` 与 `NET.IPV6` 常量判定，允许 IPv6 zone 后缀；不新增 Cilium 侧 IP 定义。
- rationale：复用既有网络能力与常量，避免重复实现和公共类型新建。

### Decision: BGP 抽象 string 目标判定

- requirements：`CiliumBGPClusterConfig`
- choice：`cilium.definitions.bgpPeer` 用 `CILIUM.BGP.AUTO_DISCOVERY` 判定目标并委托 `cilium.definitions.bgpAutoDiscovery`；未命中时按 `peerAddress` 校验 IPv4/IPv6，autoDiscovery 模板解析 mode 与必需后缀。
- rationale：mode 前缀与地址形态无歧义区分，缺失后缀可尽早失败。

### Decision: 资源元数据与作用域适配

- requirements：`资源元数据与作用域`
- choice：顶层模板写入 `_kind`/`_rkind` 并移除 `_pkind` 后委托 `definitions.objectMeta`；在 objectMeta 的 namespace 排除列表新增五个 Cilium kind 并同步契约注释。
- rationale：五资源均为 Cluster 作用域，复用既有 metadata 能力需补充排除项。

### Decision: 公共类型委托边界

- requirements：`CiliumLoadBalancerIPPool`、`CiliumL2AnnouncementPolicy`、`CiliumBGPClusterConfig`、`CiliumBGPPeerConfig`、`CiliumBGPAdvertisement`
- choice：所有 `LabelSelector` 字段先按可选字段判空，再委托 `definitions.labelSelector`，并接受其 `matchLabels` 必填非空的既有边界；不新建 Cilium 侧 LabelSelector 定义。
- rationale：规格明确要求复用，委托边界与现有能力契约一致。

## 依赖契约

### Dependency: `base.env`

- availability：`existing`
- source：`templates/base/_env.tpl`
- operation：`update`
- input：无；不读取调用方入参。
- output：可由 `fromYaml` 解析的常量 Map；新增键 `CILIUM.LB_IP_POOL.BLOCK`（blocks 简写捕获 cidr、start、stop）、`CILIUM.BGP.INSTANCE`（捕获 name、localPort、localASN、peers 内容）、`CILIUM.BGP.PEER`（捕获身份段与目标段）、`CILIUM.BGP.PEER_ID`（捕获 name、peerConfigRef.name、peerASN）、`CILIUM.BGP.PEER_SEPARATOR`（行内 peers 条目分隔符）、`CILIUM.BGP.AUTO_DISCOVERY`（捕获 mode 与可选 suffix）、`CILIUM.BGP.COMMUNITY.LARGE`（捕获三段社区）、`CILIUM.BGP.COMMUNITY.STANDARD`（捕获单段或双段社区）。
- ownership：`base.env` 只提供静态正则常量；`CILIUM.LB_IP_POOL.BLOCK` 由 `cilium.definitions.loadBalancerIPPoolIPBlock` 使用，`CILIUM.BGP.INSTANCE` 与 `CILIUM.BGP.PEER_SEPARATOR` 由 `cilium.definitions.bgpInstance` 使用，`CILIUM.BGP.PEER` 与 `CILIUM.BGP.PEER_ID` 由 `cilium.definitions.bgpPeer` 使用，`CILIUM.BGP.AUTO_DISCOVERY` 由 `cilium.definitions.bgpPeer` 与 `cilium.definitions.bgpAutoDiscovery` 使用，`CILIUM.BGP.COMMUNITY.LARGE` 与 `CILIUM.BGP.COMMUNITY.STANDARD` 由 `cilium.definitions.bgpCommunities` 使用；捕获引用、去引号与合法性校验归对应结构模板所有。

### Dependency: `definitions.objectMeta`

- availability：`existing`
- source：`templates/api-resources/Definitions/_ObjectMeta.tpl`
- operation：`update`
- input：资源上下文 map，沿用 `_kind`、`_rkind`、`_pkind`、`name`、`fullname`、`labels`、`annotations`、`namespace` 等既有字段。
- output：可嵌入 `metadata` 下的 ObjectMeta YAML 字段片段；五个 Cilium kind 不再输出 `namespace`。
- ownership：`definitions.objectMeta` 拥有 metadata 渲染与集群作用域 namespace 排除；本变更只在其 namespace 排除列表与契约注释新增 `CiliumLoadBalancerIPPool`、`CiliumL2AnnouncementPolicy`、`CiliumBGPClusterConfig`、`CiliumBGPPeerConfig`、`CiliumBGPAdvertisement`，其他字段与其他资源身份行为不变。

### Dependency: `definitions.labelSelector`

- availability：`existing`
- operation：`consume`
- 契约引用：`templates/api-resources/Definitions/_LabelSelector.tpl` 整体契约注释。
- 本次边界：只按既有能力委托 `serviceSelector`、`nodeSelector`、`advertisements`、`selector` 字段；`matchLabels` 必填且非空、`matchExpressions` 可选 string/map，调用方负责可选字段判空与 `base.map` 嵌入。

已有 `existing` + `consume` 能力（契约均见 `openspec/references/core-capabilities.md` 与所列 source 的既有 define，本次无契约差异）：

- `templates/base/_get.tpl`：`base.get`（必填字段传 `required=true`，可选字段 `required=false`，显式空整数字符串使用 `allowEmpty=false`）。
- `templates/base/_field.tpl`：`base.field`（枚举字段先归一化再传允许值列表，map/slice 字段用 `base.map`、`base.slice` 嵌入）。
- `templates/base/_types.tpl`：`base.string`、`base.bool`、`base.int`、`base.signedInt`、`base.map`、`base.slice`。
- `templates/base/_convert.tpl`：`base.string.normalize`、`base.string.enum`、`base.isFromYamlError`、`base.isFromYamlArrayError`。
- `templates/base/_scalar.tpl`：`base.scalar`、`base.scalar.bool`（空值与仅空白输出空串，显式 `false` 输出非空）、`base.scalar.int`。
- `templates/base/_validate.tpl`：`base.net.cidr`（校验并归一化 CIDR 前缀，拒绝 IPv6 zone）、`base.int.range`（闭区间校验）、`base.port`（1–65535 端口校验）。
- `base.env` 现有 `NET.IPV4`、`NET.IPV6`（允许 IPv6 zone 后缀）常量供 peerAddress 与 block 的 IP 校验复用。

## 代码边界

### `templates/base/_env.tpl`

- access：`write`
- operations：在常量 Map 顶层新增 `CILIUM` 常量子树及 8 个正则键。
- writable-scopes：`CILIUM` 常量子树（新增）。

### `templates/api-resources/Definitions/_ObjectMeta.tpl`

- access：`write`
- operations：在 `namespace` 集群作用域排除列表新增五个 Cilium kind，并同步契约注释中的排除范围。
- writable-scopes：`definitions.objectMeta` 的 namespace 排除 kind 列表与对应契约注释。

### `templates/extensions/cilium/Pools/_CiliumLoadBalancerIPPool.tpl`

- access：`write`
- operations：新建文件；新增 define `cilium.loadBalancerIPPool`。
- writable-scopes：整文件（新建）。

### `templates/extensions/cilium/Pools/_CiliumLoadBalancerIPPoolSpec.tpl`

- access：`write`
- operations：新建文件；新增 define `cilium.loadBalancerIPPoolSpec`。
- writable-scopes：整文件（新建）。

### `templates/extensions/cilium/L2/_CiliumL2AnnouncementPolicy.tpl`

- access：`write`
- operations：新建文件；新增 define `cilium.l2AnnouncementPolicy`。
- writable-scopes：整文件（新建）。

### `templates/extensions/cilium/L2/_CiliumL2AnnouncementPolicySpec.tpl`

- access：`write`
- operations：新建文件；新增 define `cilium.l2AnnouncementPolicySpec`。
- writable-scopes：整文件（新建）。

### `templates/extensions/cilium/BGP/_CiliumBGPClusterConfig.tpl`

- access：`write`
- operations：新建文件；新增 define `cilium.bgpClusterConfig`。
- writable-scopes：整文件（新建）。

### `templates/extensions/cilium/BGP/_CiliumBGPClusterConfigSpec.tpl`

- access：`write`
- operations：新建文件；新增 define `cilium.bgpClusterConfigSpec`。
- writable-scopes：整文件（新建）。

### `templates/extensions/cilium/BGP/_CiliumBGPPeerConfig.tpl`

- access：`write`
- operations：新建文件；新增 define `cilium.bgpPeerConfig`。
- writable-scopes：整文件（新建）。

### `templates/extensions/cilium/BGP/_CiliumBGPPeerConfigSpec.tpl`

- access：`write`
- operations：新建文件；新增 define `cilium.bgpPeerConfigSpec`。
- writable-scopes：整文件（新建）。

### `templates/extensions/cilium/BGP/_CiliumBGPAdvertisement.tpl`

- access：`write`
- operations：新建文件；新增 define `cilium.bgpAdvertisement`。
- writable-scopes：整文件（新建）。

### `templates/extensions/cilium/BGP/_CiliumBGPAdvertisementSpec.tpl`

- access：`write`
- operations：新建文件；新增 define `cilium.bgpAdvertisementSpec`。
- writable-scopes：整文件（新建）。

### `templates/extensions/cilium/Definitions/_CiliumLoadBalancerIPPoolIPBlock.tpl`

- access：`write`
- operations：新建文件；新增 define `cilium.definitions.loadBalancerIPPoolIPBlock`。
- writable-scopes：整文件（新建）。

### `templates/extensions/cilium/Definitions/_PeerConfigReference.tpl`

- access：`write`
- operations：新建文件；新增 define `cilium.definitions.peerConfigReference`。
- writable-scopes：整文件（新建）。

### `templates/extensions/cilium/Definitions/_DefaultGateway.tpl`

- access：`write`
- operations：新建文件；新增 define `cilium.definitions.defaultGateway`。
- writable-scopes：整文件（新建）。

### `templates/extensions/cilium/Definitions/_BGPUnnumbered.tpl`

- access：`write`
- operations：新建文件；新增 define `cilium.definitions.bgpUnnumbered`。
- writable-scopes：整文件（新建）。

### `templates/extensions/cilium/Definitions/_BGPAutoDiscovery.tpl`

- access：`write`
- operations：新建文件；新增 define `cilium.definitions.bgpAutoDiscovery`。
- writable-scopes：整文件（新建）。

### `templates/extensions/cilium/Definitions/_CiliumBGPPeer.tpl`

- access：`write`
- operations：新建文件；新增 define `cilium.definitions.bgpPeer`。
- writable-scopes：整文件（新建）。

### `templates/extensions/cilium/Definitions/_CiliumBGPInstance.tpl`

- access：`write`
- operations：新建文件；新增 define `cilium.definitions.bgpInstance`。
- writable-scopes：整文件（新建）。

### `templates/extensions/cilium/Definitions/_CiliumBGPFamilyWithAdverts.tpl`

- access：`write`
- operations：新建文件；新增 define `cilium.definitions.bgpFamilyWithAdverts`。
- writable-scopes：整文件（新建）。

### `templates/extensions/cilium/Definitions/_CiliumBGPNeighborGracefulRestart.tpl`

- access：`write`
- operations：新建文件；新增 define `cilium.definitions.bgpNeighborGracefulRestart`。
- writable-scopes：整文件（新建）。

### `templates/extensions/cilium/Definitions/_CiliumBGPTimers.tpl`

- access：`write`
- operations：新建文件；新增 define `cilium.definitions.bgpTimers`。
- writable-scopes：整文件（新建）。

### `templates/extensions/cilium/Definitions/_CiliumBGPTransport.tpl`

- access：`write`
- operations：新建文件；新增 define `cilium.definitions.bgpTransport`。
- writable-scopes：整文件（新建）。

### `templates/extensions/cilium/Definitions/_BGPInterfaceOptions.tpl`

- access：`write`
- operations：新建文件；新增 define `cilium.definitions.bgpInterfaceOptions`。
- writable-scopes：整文件（新建）。

### `templates/extensions/cilium/Definitions/_BGPServiceOptions.tpl`

- access：`write`
- operations：新建文件；新增 define `cilium.definitions.bgpServiceOptions`。
- writable-scopes：整文件（新建）。

### `templates/extensions/cilium/Definitions/_BGPCommunities.tpl`

- access：`write`
- operations：新建文件；新增 define `cilium.definitions.bgpCommunities`。
- writable-scopes：整文件（新建）。

### `templates/extensions/cilium/Definitions/_BGPAttributes.tpl`

- access：`write`
- operations：新建文件；新增 define `cilium.definitions.bgpAttributes`。
- writable-scopes：整文件（新建）。

### `templates/extensions/cilium/Definitions/_BGPAdvertisement.tpl`

- access：`write`
- operations：新建文件；新增 define `cilium.definitions.bgpAdvertisementItem`。
- writable-scopes：整文件（新建）。

## 验证设计

- 真实依赖与 fixture 边界：在 `/tmp/sd-kube-chart/cilium-templates` 建立最小 application Chart，把真实 library Chart 源码作为依赖装载，入口模板与 values 仅为 fixture；`base.env` 与 `definitions.objectMeta` 的验证必须加载仓库真实实现，不得使用同名 fixture 替代；证据按任务规则保存。
- 最小有效场景：分别渲染 `tmp-draft.md` 五个资源的最小 YAML 输入，校验固定 `apiVersion`/`kind`、必填字段、无 `namespace` 与 `status`。
- 较完整有效场景：分别渲染五个资源完整原生字段示例；覆盖 `blocks`、`bgpInstances`、`peers` 抽象 string 及同一数组混用原生对象、大小写枚举与布尔归一化、社区格式、`autoDiscovery` 两种 mode 后缀。
- 关键失败场景：缺少 `metadata`/`spec`/`advertisementType`/`gracefulRestart.enabled`，`bgpInstances` 为 0 或超过 16，`addresses` 为空，非法 CIDR/IP、非法枚举、越界数值（由 `base.int.range`/`base.port` 中断）、非法社区格式、数组元素类型非法、Selector 缺少非空 `matchLabels`。
- 正则边界场景：覆盖 `blocks`、`bgpInstances`、`peers`、`autoDiscovery` 的典型匹配、边界匹配（最小 1 段、最多 3 段、无 `:localPort`/`#localASN`、无 `@peerConfigRef.name`/`#peerASN`、IPv6 zone、含 `-` 的接口名）、不匹配、可选捕获为空与非法输入类型；`CILIUM` 常量必须经真实 `base.env` 加载。
- 互斥与 CEL 场景：`advertisementType` 与 `service`/`interface`/`selector`、`peerAddress` 与 `autoDiscovery`、`autoDiscovery.mode` 与 `defaultGateway`/`unnumbered` 的成对/缺失/多余组合，以及 `keepAliveTimeSeconds <= holdTimeSeconds` 的显式值、默认值补足边界与违例。
- 元数据回归场景：五个 Cilium kind 均不输出 `namespace`；`Service` 等既有资源身份的 `namespace` 行为保持不变。
