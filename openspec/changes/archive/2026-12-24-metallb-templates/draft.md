---
change-id: metallb-templates
updated_at: "2026-12-24T11:15:38Z"
---

# MetalLB 模板

## 目标

- 为 `tmp-draft.md` 列出的 MetalLB 资源创建 Helm 模板，字段约束以其 CRD schema 核对结果为基准。

## 需求

- 覆盖 `tmp-draft.md` 中的 6 个资源：`IPAddressPool`、`L2Advertisement`、`BGPAdvertisement`、`BGPPeer`（`metallb.io/v1beta2`）、`BFDProfile`、`Community`。
- 模板命名以 `metallb` 开头。
- 目录归属：
  - `IPAddressPool` 放 `templates/extensions/metallb/Pools`
  - `L2Advertisement` 放 `templates/extensions/metallb/L2`
  - `BGPAdvertisement`、`BGPPeer`、`BFDProfile`、`Community` 放 `templates/extensions/metallb/BGP`
- 字段的必填、可选、取值范围与枚举值对齐 `tmp-draft.md` 的 CRD schema 核对结果。
- 参考 `https://metallb.universe.tf/apis/`（MetalLB API reference）补充字段语义与默认值说明；API 版本与字段以文档为准。
- 复用现有 `definitions.*` / `base.*` 能力，不为 `LabelSelector`、`SecretReference`、`ObjectMeta`、`Duration` 等公共类型新建 MetalLB 侧定义。
- 模板分层：资源目录只放顶层资源模板与 `*Spec` 模板；其余类型根据分析放入 `Definitions` 或其他目录。
- 将 `https://metallb.universe.tf/apis/` 写入 `templates/extensions/README.md` 的扩展项目文档参考。

## 期望输入格式

## 约束

- 遵循项目 Helm library Chart 规范与现有模板约定。
- `https://metallb.universe.tf/apis/` 中 `metallb.io/v1beta1` 与 `metallb.io/v1beta2` 均有文档；`BGPPeer` 在文档中仅属于 `v1beta2`，本次只提供 `v1beta2`。

## 非目标

- 未在 `tmp-draft.md` 列出的 MetalLB 资源（`ConfigurationState`、`ServiceBGPStatus`、`ServiceL2Status` 等）不在本次范围。

## 验收

- 6 个资源均存在对应 `metallb*` 模板，且渲染输出字段符合 `tmp-draft.md` 标注的必填、可选、范围与枚举约束。
- 模板目录归属与上述约定一致，公共类型复用 `Definitions` 目录。
- `templates/extensions/README.md` 包含 MetalLB API 参考链接。

## 开放问题

- 无。
