---
change-id: fix-definitions-node-selector-requirement
updated_at: "2026-11-29T15:55:41Z"
---

# 移除 definitions.nodeSelectorRequirement 多余的空输入守卫

## 目标

- 移除 `templates/api-resources/Definitions/_NodeSelectorRequirement.tpl` 中多余的 `{{- if . }}` 守卫，使模板结构与其他 Definitions 模板保持一致。
- 空 map 入参不再被静默接受，由必填校验直接中断。

## 需求

- 删除 `definitions.nodeSelectorRequirement` 顶层的 `{{- if . }}` 守卫及其闭合 `{{- end }}`。
- 非空入参的渲染结果保持不变。
- 空 map 入参因 `key` 必填缺失中断渲染，错误消息沿用 `base.get` 自身前缀。
- 模板头注释同步声明空 map 触发必填失败，不再声明“空 map 直接返回空字符串”。

## 期望输入格式

<!-- 只填写用户明确指定的本次特殊限制。 -->

## 约束

<!-- 只填写用户明确指定的本次特殊限制。 -->

## 非目标

- 不调整 key、operator、values 的取值链路、别名识别、校验规则与输出形态。
- 不为空 map 保留静默返回或其他兼容路径。
- 不处理其他 Definitions 模板。

## 验收

- 模板中不再存在 `{{- if . }}` 顶层守卫。
- 非空入参渲染输出与修改前一致。
- 空 map 入参中断渲染，错误为 `[base.get] 'key': required field is missing or empty`。
- 模板头注释描述的行为与实际一致。

## 开放问题

- 无。当前唯一调用方 `definitions.nodeSelectorTerm.requirementList` 在归一化阶段已跳过空 map 条目并保证 key、operator 非空，空 map 只会来自直接调用。
