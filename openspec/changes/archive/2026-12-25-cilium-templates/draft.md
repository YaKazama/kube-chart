---
change-id: cilium-templates
updated_at: "2026-12-24T15:08:01Z"
---

# Cilium LB-IPAM 模板支持

## 目标

- 为 Helm library Chart 提供 `tmp-draft.md` 中 Cilium LB-IPAM 与 BGP 五个资源的模板：`CiliumLoadBalancerIPPool`、`CiliumL2AnnouncementPolicy`、`CiliumBGPClusterConfig`、`CiliumBGPPeerConfig`、`CiliumBGPAdvertisement`。
- 模板输出覆盖 `tmp-draft.md` 的完整 YAML 示例及 schema 核对结果。
- 模板文件存放于 `templates/extensions/cilium/`：`CiliumLoadBalancerIPPool` 放 `Pools`，`CiliumL2AnnouncementPolicy` 放 `L2`，`CiliumBGPClusterConfig` / `CiliumBGPPeerConfig` / `CiliumBGPAdvertisement` 放 `BGP`；其他模板按分析放 `Definitions` 或其他目录。

## 需求

- 补齐缺失的 `CiliumBGPPeerConfig` 模板。
- 支持原生格式和抽象 string。
- 枚举值、范围、IP 等在渲染前完成归一化或校验；IP 地址与 CIDR 格式校验在渲染前执行。
- 枚举值与布尔值等占位字段不区分大小写匹配，归一化时以官方 schema 给出的值为准。
- `CiliumLoadBalancerIPPool` 仅提供 `cilium.io/v2`。
- `CiliumLoadBalancerIPPool` 的 `spec.serviceSelector` 复用 `definitions.labelSelector`。
- `CiliumLoadBalancerIPPool` 的 `spec.blocks` 接受 string array，格式 `[cidr] [start] [stop]`，分隔符为空格或逗号；`cidr` 必填，`start` 与 `stop` 可选。
- `CiliumL2AnnouncementPolicy` 的 `spec.nodeSelector` 与 `spec.serviceSelector` 复用 `definitions.labelSelector`。
- `CiliumBGPClusterConfig` 的 `bgpInstances[]` 支持抽象 string array，格式 `<name>[:localPort][#localASN] peers (<name>[@peerConfigRef.name][#peerASN] -> <peerAddress|<autoDiscovery.mode>[-autoDiscovery.defaultGateway.addressFamily|autoDiscovery.unnumbered.interface]>, ...)`，小括号内多组元素间用 `,\s+` 分隔符。
- `CiliumBGPClusterConfig` 的 `bgpInstances[].peers[]` 支持抽象 string array，格式 `<name>[@peerConfigRef.name][#peerASN] -> <peerAddress|<autoDiscovery.mode>[-autoDiscovery.defaultGateway.addressFamily|autoDiscovery.unnumbered.interface]>`，`->` 为固定介定词且前后允许任意数量的空格。
- `CiliumBGPClusterConfig` 的 `bgpInstances[].peers[]` 中 `peerAddress` 与 `autoDiscovery` 严格互斥且二选一，不能同时设置或同时为空。
- `autoDiscovery` 抽象 string 中 `mode` 后的 `-` 后缀表示 `defaultGateway.addressFamily` 或 `unnumbered.interface`，缺少该后缀时中断渲染。
- 同一数组内允许混用原生对象元素与抽象 string 元素，逐元素各自选择形态。
- `CiliumBGPPeerConfig` 的 `families[].advertisements` 复用 `definitions.labelSelector`。
- 渲染前执行 CEL 互斥与范围约束校验，包括 `advertisementType` 与 `service`/`interface`/`selector`、`autoDiscovery.mode` 与 `defaultGateway`/`unnumbered`、`keepAliveTimeSeconds <= holdTimeSeconds`。

## 期望输入格式

- 原生对象格式与抽象 string 格式并存；数组元素可逐项选择形态。
- `spec.blocks` 抽象 string array 元素格式：`[cidr] [start] [stop]`，分隔符为空格或逗号。
- `bgpInstances[]` 与 `bgpInstances[].peers[]` 抽象 string array 元素格式见需求。

## 约束

- 遵循项目 Helm library Chart 规范与现有模板约定。
- 复用现有 `definitions.labelSelector`、`definitions.objectMeta` 与 `base.*` 能力，不为公共类型新建 Cilium 侧定义。
- 抽象 string 的正则解析常量统一归 `base.env`。

## 非目标

- `tmp-draft.md` 五个资源之外的 Cilium CRD 资源。
- `CiliumLoadBalancerIPPool` 的 deprecated `v2alpha1` 版本。

## 验收

- 五个资源均存在对应模板，且渲染输出符合 `tmp-draft.md` 标注的必填、可选、范围与枚举约束。
- 原生对象与抽象 string 输入均能正确渲染，数组内混用两种形态正常。
- 非法 IP/CIDR、越界值、非法枚举、互斥冲突在渲染前中断并给出明确失败信息。
- 目录归属符合 `templates/extensions/cilium/` 下的 `Pools`、`L2`、`BGP`、`Definitions` 划分。

## 开放问题

- 无。
