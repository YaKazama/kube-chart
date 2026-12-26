---
change-id: fix-cilium-bgp-cluster-config-bgp-instances
updated_at: "2026-12-26T08:13:53Z"
---

# 修正 CiliumBGPClusterConfig bgpInstances 的 peers 分隔符

## 目标

- 调整 `CiliumBGPClusterConfig.bgpInstances` 抽象 string 中 `peers (...)` 括号内多元素分组的分隔符。
- 使 `->` 与固定界定词 `peers` 一样作为整体语法，不参与实际取值，同时保留其前后任意数量空格。

## 需求

- `bgpInstances` 抽象 string 的 `peers (...)` 括号内，多元素分组分隔符更换为「空格或逗号」。
- `->` 作为整体，不参与实际取值；与 `peers` 固定界定词等价，仅是语法结构。
- `->` 前后允许任意数量空格，且这些空格不得被当作多元素分组分隔符。
- `peers` 固定界定词与括号解析规则不变。
- 空格与逗号可混用、连续分隔符折叠，且允许括号内首尾空白。
- 现有仅接受逗号分隔的旧输入保持兼容，属于天然兼容子集。
- `examples/` 目录下的相关示例与说明同步修正，包括 `examples/cilium/CiliumBGPClusterConfig.yaml` 与 `examples/README.md` 中的 `peers (...)` 分隔符描述和示例。

## 期望输入格式

- `bgpInstances` 抽象 string 形态：`<name>[:localPort][#localASN] peers (<peer>, ...)`。
- `peers (...)` 内单个 peer 仍保持 `<name>[@peerConfigRef.name][#peerASN] -> <target>` 语义。
- `->` 两侧可写任意数量空格，例如 `peer-a -> DefaultGateway-ipv4` 与 `peer-a->DefaultGateway-ipv4` 均属于同一 peer。
- 多元素之间使用空格或逗号分隔，例如 `peers (peer-a -> DefaultGateway-ipv4 peer-b -> Unnumbered-eth1)` 和 `peers (peer-a -> DefaultGateway-ipv4, peer-b -> Unnumbered-eth1)`。

## 约束

- 只涉及 `bgpInstances` 抽象 string 中 `peers (...)` 括号内的多元素分隔语义；`->` 不参与实际取值。
- `->` 前后空格属于语法空白，不作为 peer 分组分隔依据。

## 非目标

- 不改变 `bgpInstances[].peers[]` 原生对象字段的结构与校验。
- 不改变 `CiliumBGPClusterConfig` 其他字段、其他 Cilium 资源或 `CiliumBGPPeer` 字段语义。
- 不扩大到其他模板中与 `->` 无关的小括号列表分隔符。
- 不修改 `examples/` 以外的用户文档或其他 Cilium 样例（除本变更明确涉及的相关示例外）。

## 验收

- `peers (...)` 括号内使用空格分隔多个 peer 时，可正确解析为多个 peer 元素。
- `peers (...)` 括号内使用逗号分隔多个 peer 时，可正确解析为多个 peer 元素。
- `peers (...)` 括号内混用空格与逗号分隔多个 peer 时，可正确解析为多个 peer 元素。
- `->` 前后带任意数量空格时，整个 peer 不被错误拆分，且 `->` 本身不出现在 peer 身份或目标取值中。
- 现有使用 `, ` 分隔的标准写法渲染结果保持兼容。

## 开放问题

- 无
