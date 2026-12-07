---
change-id: core-node-spec
updated_at: "2026-12-07T10:43:15Z"
---

# core.nodeSpec 节点规格渲染

## 目标

- 新增核心命名模板 `core.nodeSpec`，由父模板透传的上下文渲染 NodeSpec 字段片段；既有 `core.node` 已按名称依赖该模板。
- 字段顺序与 `v1.36.0` NodeSpec 参考一致，便于对照审阅。

## 需求

- 调用约定：父模板透传 `.`，模板从该上下文读取字段。
- 字段集合、类型与顺序以 `v1.36.0` NodeSpec 为准：`podCIDR`、`podCIDRs`、`providerID`、`taints`、`unschedulable`。
- 所有字段可选；空字符串、空数组、空对象与 null 视同未提供，不渲染 `null` 或空容器。
- `podCIDRs` 元素按逗号拆分并去除首尾空白，剔除空项后按首次出现顺序去重；去重后最多 2 个条目，超过时中断渲染。
- 不处理 `configSource`、`externalID`，即使上下文提供也不输出。
- `taints` 子项以命名模板 `definitions.taint` 名称占位输出，本次不创建该模板。
- `taints` 收集后的结果必须去重、去空，且一律使用 Helm/Sprig 内置函数完成，不自行实现比较或遍历剔除逻辑。

## 期望输入格式

- 上下文：父模板透传的 `.`。

## 约束

- 仅使用 Helm 内置函数、Go Template、Sprig 与 Helm 特有函数。
- 既有 `core.node` 以 `include "core.nodeSpec" . | fromYaml` 调用，并对非法 YAML 或空输出中断；本模板只输出字段片段，不含 `spec` 父键与资源外壳。
- 模板保持无副作用：除渲染输出外不修改上下文。

## 非目标

- 不处理 `configSource`。
- 不处理 `externalID`。
- 不创建 `definitions.taint` 子模板。
- 不修改 `core.node`。

## 验收

- 只提供部分字段时，输出仅包含这些字段，顺序为 `podCIDR` → `podCIDRs` → `providerID` → `taints` → `unschedulable`。
- 字段值为空字符串、空数组、空对象或 null 时，该字段不出现。
- `podCIDRs` 含空项、重复项或逗号分隔值时，输出已拆分、去空并去重；去重后超过 2 个条目时渲染中断。
- 提供 `configSource` 或 `externalID` 时，输出不包含这两个键。
- `taints` 含重复项或空项时，输出已去重、去空。
- 无任何字段输入时输出空内容，由 `core.node` 按既有契约中断。

## 开放问题

- 无。
