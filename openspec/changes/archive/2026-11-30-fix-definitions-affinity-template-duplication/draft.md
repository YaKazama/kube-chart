---
change-id: fix-definitions-affinity-template-duplication
updated_at: "2026-11-30T08:13:20Z"
---

# 收束 affinity 模板的同构重复

## 目标

- 消除 affinity 相关模板中的同构重复：3 份 `schedulingValue`、pod/anti 的 3 对调度 helper，以及 `_PreferredSchedulingTerm` 与 `_WeightedPodAffinityTerm` 的公共 weight/term 逻辑。
- 保持现有渲染结果与失败触发条件不变；失败消息前缀按需求统一。

## 需求

- 收束 `definitions.nodeAffinity.schedulingValue`、`definitions.podAffinity.schedulingValue`、`definitions.podAntiAffinity.schedulingValue` 三份短/长键折叠逻辑。
- 收束 `definitions.podAffinity.termList`、`definitions.podAffinity.weightedTermList`、`definitions.podAffinity.weightedTerm` 与 `definitions.podAntiAffinity` 对应三份的同构实现。
- 收束 `definitions.preferredSchedulingTerm` 与 `definitions.weightedPodAffinityTerm` 的公共 weight 校验与 term 渲染逻辑。
- 共享 helper 的失败消息统一为 `[<owner 模板名>] <字段路径>: <原因>`；owner 为 `definitions.nodeAffinity`、`definitions.podAffinity`、`definitions.podAntiAffinity`、`definitions.preferredSchedulingTerm`、`definitions.weightedPodAffinityTerm`。
- 现有 preferred/required、短键/长键、同级 `*Alias`、元素级术语归一化的输入形态与输出 YAML 保持不变。

## 约束

- 抽出的公共模板默认放 `base/_k8s.tpl`；例外：`weightedTerm` 的 `weight`/`podAffinityTerm` 归一化放 `_WeightedPodAffinityTerm.tpl`，不进 `base`。
- 抽出的公共 helper 只处理数据，不直接渲染字段；最终字段由 `definitions.*` 消费方调用 `base.field` 渲染。
- `base` 侧新增模板不得引用 `definitions.*`。
- 不得形成 include 回环。

## 非目标

- 其他同构重复项不在本次处理，后续单独 change 统一处理。
- 不改变 `definitions.affinity` 的纯委托职责。
- 不改 `base.get`、`base.field`、`base.int` 等既有 base 能力契约。
- 不新增或修改 Kubernetes API 字段、短键或默认值。

## 验收

- 本次纳入的重复在收束后各只剩一份实现。
- nodeAffinity、podAffinity、podAntiAffinity、`preferredSchedulingTerm`、`weightedPodAffinityTerm` 的现有成功场景输出与收束前一致。
- 现有失败触发条件不变；失败消息前缀统一为 owner 模板名，且仍包含字段路径。
- 抽出的公共 helper 只返回数据，`definitions.*` 消费方负责最终字段渲染。
- `_PreferredSchedulingTerm` 与 `_WeightedPodAffinityTerm` 对子模板空输出的现有差异保持不变。
- 在最小 application Chart 中通过 `helm template`。
- include 图无回环，`base/_k8s.tpl` 不引用 `definitions.*`。

## 开放问题

- 无。
