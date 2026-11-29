---
change-id: fix-definitions-affinity
updated_at: "2026-11-29T09:00:01Z"
---

# 修复 definitions.affinity 原生 map 兼容性

## 目标

- 修复 `definitions.affinity` 对 `nodeAffinity`、`podAffinity`、`podAntiAffinity` 原生 Kubernetes `Affinity` map 的不兼容，并统一三者契约。

## 需求

- 原生 `Affinity` map 的调度键使用官方长键 `preferredDuringSchedulingIgnoredDuringExecution` 和 `requiredDuringSchedulingIgnoredDuringExecution`。
- 保留显式短键 `preferred`、`required` 作为兼容输入。
- 同一子结构内短键与对应长键同时存在时中断渲染，不按优先级静默选择。
- 三个子结构统一支持原生格式与抽象兼容格式，并按原生结构归一化后渲染。
- `nodeAffinity` 接受原生 `requiredDuringSchedulingIgnoredDuringExecution.nodeSelectorTerms` 与 `preferredDuringSchedulingIgnoredDuringExecution[].preference`，同时保留现有抽象形态。
- `podAffinity`、`podAntiAffinity` 维持原生与抽象形态支持，并与 `nodeAffinity` 使用一致的冲突规则。
- 术语级同时出现原生容器键与抽象同级字段时中断渲染，三个子结构规则一致。

## 期望输入格式

<!-- 只填写用户明确指定的本次特殊限制。 -->

- 原生格式：由 `nodeAffinity`、`podAffinity`、`podAntiAffinity` 组成的标准 Kubernetes `Affinity` map，调度键使用官方长键。
- 抽象兼容格式：调度键可使用 `preferred`、`required` 短键，术语可使用元素级字段；归一化结果按原生结构输出。

## 约束

- 逐级处理：`definitions.affinity` 只处理自身三个子结构键并将子结构交给对应模板，不处理 `preferred`、`required` 或术语字段。
- `definitions.nodeAffinity`、`definitions.podAffinity`、`definitions.podAntiAffinity` 各自处理自身的调度键与术语级结构，只清洗直接子模板所需的结构，不越权处理下层字段。

## 验收

- 传入使用官方长键的原生 `Affinity` map 时渲染成功，输出与输入语义一致。
- 三个子结构分别覆盖 required、preferred 以及两者同时存在的原生输入。
- 短键输入仍可渲染，输出与等价长键输入一致。
- 同一子结构中短键与对应长键同时存在时渲染中断并给出明确错误。
- 术语级原生容器键（`preference`、`podAffinityTerm`）与抽象同级字段同时存在时渲染中断并给出明确错误。
- `nodeAffinity` 的原生 `nodeSelectorTerms` 与 `preference` 结构不再失败或丢失内容。
