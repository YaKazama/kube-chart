# Cilium LB-IPAM 模板支持任务

## 实施

- [x] T1 `templates/base/_env.tpl`：在常量 Map 顶层新增 `CILIUM` 子树及 `LB_IP_POOL.BLOCK`、`BGP.INSTANCE`、`BGP.PEER`、`BGP.PEER_ID`、`BGP.PEER_SEPARATOR`、`BGP.AUTO_DISCOVERY`、`BGP.COMMUNITY.LARGE`、`BGP.COMMUNITY.STANDARD` 正则常量。
- [x] T2 `templates/api-resources/Definitions/_ObjectMeta.tpl`：在 `namespace` 集群作用域排除列表新增五个 Cilium kind，并同步契约注释中的排除范围。
- [x] T3 `templates/extensions/cilium/Definitions/_CiliumLoadBalancerIPPoolIPBlock.tpl`：新建 `cilium.definitions.loadBalancerIPPoolIPBlock` 模板，解析原生对象与 blocks 抽象 string 并校验 CIDR/IP。
- [x] T4 `templates/extensions/cilium/Pools/_CiliumLoadBalancerIPPoolSpec.tpl`：新建 `cilium.loadBalancerIPPoolSpec` 模板，渲染 `allowFirstLastIPs`、`blocks`、`disabled` 与 `serviceSelector`。
- [x] T5 `templates/extensions/cilium/Pools/_CiliumLoadBalancerIPPool.tpl`：新建 `cilium.loadBalancerIPPool` 模板，渲染资源头、metadata 与必填 spec 委托。
- [x] T6 `templates/extensions/cilium/L2/_CiliumL2AnnouncementPolicySpec.tpl`：新建 `cilium.l2AnnouncementPolicySpec` 模板，渲染 `externalIPs`、`interfaces`、`loadBalancerIPs`、`nodeSelector` 与 `serviceSelector`，无有效字段时输出空字符串。
- [x] T7 `templates/extensions/cilium/L2/_CiliumL2AnnouncementPolicy.tpl`：新建 `cilium.l2AnnouncementPolicy` 模板，渲染资源头、metadata 与可选 spec 委托。
- [x] T8 `templates/extensions/cilium/Definitions/_DefaultGateway.tpl`：新建 `cilium.definitions.defaultGateway` 模板，渲染并校验 `addressFamily` 枚举。
- [x] T9 `templates/extensions/cilium/Definitions/_BGPUnnumbered.tpl`：新建 `cilium.definitions.bgpUnnumbered` 模板，渲染并校验 `interface` 必填与长度。
- [x] T10 `templates/extensions/cilium/Definitions/_BGPAutoDiscovery.tpl`：新建 `cilium.definitions.bgpAutoDiscovery` 模板，解析原生对象与 `<mode>-<suffix>` 简写，校验 mode 与 `defaultGateway`/`unnumbered` 互斥及 CEL，并委托对应子结构。
- [x] T11 `templates/extensions/cilium/Definitions/_PeerConfigReference.tpl`：新建 `cilium.definitions.peerConfigReference` 模板，渲染并校验必填 `name`。
- [x] T12 `templates/extensions/cilium/Definitions/_CiliumBGPPeer.tpl`：新建 `cilium.definitions.bgpPeer` 模板，解析原生对象与 peer 抽象 string，校验 `peerAddress` 与 `autoDiscovery` 互斥及 ASN 范围，并委托 `cilium.definitions.bgpAutoDiscovery` 与 `cilium.definitions.peerConfigReference`。
- [x] T13 `templates/extensions/cilium/Definitions/_CiliumBGPInstance.tpl`：新建 `cilium.definitions.bgpInstance` 模板，解析原生对象与实例抽象 string，校验 `name` 长度与 `localASN`/`localPort` 范围，并逐元素委托 `cilium.definitions.bgpPeer`。
- [x] T14 `templates/extensions/cilium/BGP/_CiliumBGPClusterConfigSpec.tpl`：新建 `cilium.bgpClusterConfigSpec` 模板，渲染必填 `bgpInstances`（1–16 项）并逐元素委托 `cilium.definitions.bgpInstance`，渲染可选 `nodeSelector`。
- [x] T15 `templates/extensions/cilium/BGP/_CiliumBGPClusterConfig.tpl`：新建 `cilium.bgpClusterConfig` 模板，渲染资源头、metadata 与必填 spec 委托。
- [x] T16 `templates/extensions/cilium/Definitions/_CiliumBGPFamilyWithAdverts.tpl`：新建 `cilium.definitions.bgpFamilyWithAdverts` 模板，渲染并校验 `afi`、`safi` 枚举，委托 `definitions.labelSelector` 渲染可选 `advertisements`。
- [x] T17 `templates/extensions/cilium/Definitions/_CiliumBGPNeighborGracefulRestart.tpl`：新建 `cilium.definitions.bgpNeighborGracefulRestart` 模板，渲染必填 `enabled` 与可选 `restartTimeSeconds` 范围校验。
- [x] T18 `templates/extensions/cilium/Definitions/_CiliumBGPTimers.tpl`：新建 `cilium.definitions.bgpTimers` 模板，渲染三个可选计时字段、校验各自范围及默认值补足后的 `keepAliveTimeSeconds <= holdTimeSeconds`。
- [x] T19 `templates/extensions/cilium/Definitions/_CiliumBGPTransport.tpl`：新建 `cilium.definitions.bgpTransport` 模板，渲染 `peerPort` 范围校验与 `sourceInterface`，无有效字段时输出空字符串。
- [x] T20 `templates/extensions/cilium/BGP/_CiliumBGPPeerConfigSpec.tpl`：新建 `cilium.bgpPeerConfigSpec` 模板，渲染 `authSecretRef`、`ebgpMultihop`、`families`、`gracefulRestart`、`timers` 与 `transport` 并委托对应子结构。
- [x] T21 `templates/extensions/cilium/BGP/_CiliumBGPPeerConfig.tpl`：新建 `cilium.bgpPeerConfig` 模板，渲染资源头、metadata 与必填 spec 委托。
- [x] T22 `templates/extensions/cilium/Definitions/_BGPInterfaceOptions.tpl`：新建 `cilium.definitions.bgpInterfaceOptions` 模板，渲染并校验必填 `name`。
- [x] T23 `templates/extensions/cilium/Definitions/_BGPServiceOptions.tpl`：新建 `cilium.definitions.bgpServiceOptions` 模板，渲染必填 `addresses` 枚举数组并校验 `aggregationLengthIPv4`/`aggregationLengthIPv6` 范围。
- [x] T24 `templates/extensions/cilium/Definitions/_BGPCommunities.tpl`：新建 `cilium.definitions.bgpCommunities` 模板，校验并渲染 `large`、`standard` 与 `wellKnown` 字符串数组。
- [x] T25 `templates/extensions/cilium/Definitions/_BGPAttributes.tpl`：新建 `cilium.definitions.bgpAttributes` 模板，委托 `cilium.definitions.bgpCommunities` 并渲染 `localPreference`。
- [x] T26 `templates/extensions/cilium/Definitions/_BGPAdvertisement.tpl`：新建 `cilium.definitions.bgpAdvertisementItem` 模板，渲染 `advertisementType` 并校验与 `service`、`interface`、`selector` 的 CEL 互斥，委托各嵌套结构。
- [x] T27 `templates/extensions/cilium/BGP/_CiliumBGPAdvertisementSpec.tpl`：新建 `cilium.bgpAdvertisementSpec` 模板，渲染必填 `advertisements` 数组并逐元素委托 `cilium.definitions.bgpAdvertisementItem`。
- [x] T28 `templates/extensions/cilium/BGP/_CiliumBGPAdvertisement.tpl`：新建 `cilium.bgpAdvertisement` 模板，渲染资源头、metadata 与必填 spec 委托。

## 验证

- [x] V1 `templates/extensions/cilium`：在 `/tmp/sd-kube-chart/cilium-templates` 最小 application Chart 挂载真实 library Chart 源码，用 `helm template` 渲染 `tmp-draft.md` 五个资源的最小输入；预期输出固定 `apiVersion`/`kind` 与必填字段，五个资源均无 `namespace`、`status`，覆盖需求 `资源元数据与作用域` 与 `CiliumLoadBalancerIPPool`、`CiliumL2AnnouncementPolicy`、`CiliumBGPClusterConfig`、`CiliumBGPPeerConfig`、`CiliumBGPAdvertisement` 的最小场景。
- [x] V2 `templates/extensions/cilium`：在最小 application Chart 中加载真实 library Chart 源码（fixture 只提供入口模板与 values），渲染五个资源完整原生字段、`blocks`/`bgpInstances`/`peers` 抽象 string 及同一数组混用场景，覆盖需求 `通用输入与校验` 与各资源完整场景的大小写枚举/布尔归一化及 `autoDiscovery` 两种 mode 后缀；预期输出符合 schema 归一化结果。
- [x] V3 `templates/base/_env.tpl`：经真实 `base.env` 加载 `CILIUM` 常量（不使用同名 fixture），对 `blocks`、`bgpInstances`、`peers`、`autoDiscovery` 覆盖需求 `通用输入与校验` 的典型匹配、边界匹配、可选捕获为空、不匹配与非法输入类型；预期匹配成功渲染，不匹配或类型非法中断并给出明确失败信息。
- [x] V4 `templates/extensions/cilium`：加载真实 library Chart 源码，渲染需求 `通用输入与校验` 与各资源失败场景：缺少必填字段或空必填集合、`bgpInstances` 为 0 或 17、`addresses` 为空、非法 CIDR/IP/枚举/社区格式、数值越界、元素类型非法与 selector 缺少非空 `matchLabels`；预期 `helm template` 非零退出且失败信息给出明确失败原因。
- [x] V5 `templates/extensions/cilium`：加载真实 library Chart 源码，渲染需求 `CiliumBGPClusterConfig`、`CiliumBGPPeerConfig`、`CiliumBGPAdvertisement` 的互斥与 CEL 场景：`advertisementType` 与 `service`/`interface`/`selector`、`peerAddress` 与 `autoDiscovery`、`autoDiscovery.mode` 与 `defaultGateway`/`unnumbered` 的成对/缺失/多余组合，以及 `keepAliveTimeSeconds <= holdTimeSeconds` 的显式值、默认 30/90 补足边界与违例；预期合法输入通过、违例输入中断且不注入默认字段。
- [x] V6 `templates/api-resources/Definitions/_ObjectMeta.tpl`：加载真实 `definitions.objectMeta`，验证需求 `资源元数据与作用域` 中五个 Cilium kind 不输出 `namespace`，并验证 `Service` 等既有资源身份的 `namespace` 输出行为保持不变。
