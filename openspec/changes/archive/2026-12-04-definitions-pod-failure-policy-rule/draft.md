---
change-id: definitions-pod-failure-policy-rule
updated_at: "2026-12-04T14:59:01Z"
---

# definitions.podFailurePolicyRule

## 目标

- 新增核心命名模板 `definitions.podFailurePolicyRule`，渲染 Kubernetes `PodFailurePolicyRule` 字段片段。

## 需求

- action 必填，取值限于官方枚举：`Count`、`FailIndex`、`FailJob`、`Ignore`。
- onExitCodes 与 onPodConditions 互斥必填：两者必须恰好出现一个。
- 「出现」按键存在判定：键存在即计入互斥，`null` 与显式空 map 也算出现，且唯一选中后其值为 `null` 或空 map 时中断。
- onExitCodes 为单值 map，委托子模板 `definitions.podFailurePolicyOnExitCodesRequirement`。
- onPodConditions 为 map 数组，元素委托子模板 `definitions.podFailurePolicyOnPodConditionsPattern`。
- onPodConditions 接受 1 - 20 个元素，空数组时中断渲染。
- 父模板 `definitions.podFailurePolicy` 的 `rules` 数量校验与本模板的 `onPodConditions` 统一为同一写法。
- 渲染字段顺序与官方 API 一致：`action` → `onExitCodes` → `onPodConditions`。

## 期望输入格式

- 上下文：原生 map，不解析字符串简写。

## 约束

- 子模板 `definitions.podFailurePolicyOnExitCodesRequirement` 与 `definitions.podFailurePolicyOnPodConditionsPattern` 本次只占位引用，不创建。
- 父模板 `definitions.podFailurePolicy` 的 `rules` 校验本次随本 change 改造为统一写法，并删除逐项委托后不可达的空内容判断；对合法输入其对外行为不变：空数组仍由 `base.get` 必填模式中断，21 项仍以 `[definitions.podFailurePolicy] rules` 前缀中断，元素为无效 YAML 仍以 `rules[<index>]` 中断。
- 子模板的失败表现与消息归属由子模板自身持有：本模板不包装其失败消息，也不代为判断其返回值内部结构。
- 验证时假设两个子模板的返回值正确，只验证本模板自身的取值、互斥、数量与渲染行为。
- 数量上限按字段归属分别校验：`rules` 的 1 - 20 由拥有该集合的父模板 `definitions.podFailurePolicy` 负责，`onPodConditions` 的 1 - 20 由本模板负责；两层都不校验对方字段的数量。

## 非目标

- 不创建上述两个子模板。

## 验收

- 渲染结果字段顺序为 `action`、`onExitCodes`、`onPodConditions`，未出现的字段不输出。
- action 缺失或不在枚举内时中断渲染。
- onExitCodes 与 onPodConditions 同时出现或同时缺失时中断渲染。
- 唯一选中的字段为 `null` 或空 map 时中断渲染。
- onPodConditions 为空数组或超过 20 个元素时中断渲染。
- 父模板 `rules` 的数量校验与 `onPodConditions` 保持同一形态：一次取 `len`，同一条件判断 1 - 20 的下界与上界，失败消息复用同一数量值。

## 开放问题

- 无。
