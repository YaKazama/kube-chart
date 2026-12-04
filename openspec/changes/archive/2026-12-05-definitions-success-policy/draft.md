---
change-id: definitions-success-policy
updated_at: "2026-12-04T16:57:23Z"
---

# definitions.successPolicy

## 目标

- 新增共享结构模板 `definitions.successPolicy`，渲染 Kubernetes `SuccessPolicy` 字段片段。

## 需求

- 上下文为原生 map，不是 YAML 字符串；不解析字符串简写。
- `rules` 必填，是唯一字段。
- `rules` 必须为 array，元素数量必须为 1 至 20；缺失、为 `null`、为空数组、不是 array 或数量越界时中断渲染并指出 `rules`。
- `rules` 的每个元素必须为 map；不是 map 时中断渲染并指出 `rules[<index>]`。
- 按输入顺序逐项以元素自身为上下文委托 `definitions.successPolicyRule`，不包装、不拆分。
- 子模板返回非法 YAML 时中断渲染并指出 `rules[<index>]`，不跳过该元素。
- 本模板主动产生的失败消息使用 `[definitions.successPolicy]` 前缀并携带 `rules` 或 `rules[<index>]` 路径；子模板自身的失败消息保持其自身前缀，不被包装或改写。
- 本模板不判断子模板返回内容是否为空。
- 只输出 `rules`，不含 `successPolicy` 父键、`apiVersion` 或 `kind`。
- 同级 `rulesAlias` 生效；除 `rules` 及其同级别名以外的入参字段静默忽略。

## 期望输入格式

- 上下文：原生 map。
- `rules`：原生 array，元素为原生 map。

## 约束

- 行为与失败边界对齐现有 `definitions.podFailurePolicy`（`templates/api-resources/Definitions/_PodFailurePolicy.tpl`）：同一个 `base.get` 必填取值、同一 1-20 数量门禁、同一元素 map 门禁、同一"仅做 YAML 解析保护"的委托形态。
- 子模板 `definitions.successPolicyRule` 只用名称占位，本次不创建。
- 不新增或修改 `base.*` 基础模板。

## 非目标

- 不创建 `definitions.successPolicyRule`。
- 不实现 `SuccessPolicyRule` 的 `succeededIndexes`、`succeededCount` 等字段。
- 不修改 `batch.jobSpec` 或其他资源模板。

## 验收

- 合法的原生 map 输入渲染出包含 `rules` 的 `SuccessPolicy` 片段；1、3、20 个元素均渲染成功且顺序与输入一致。
- `rules` 缺失、为 `null`、为空数组时中断渲染并指出 `rules`。
- `rules` 不是 array 时中断渲染并指出 `rules`。
- `rules` 超过 20 个元素时中断渲染并指出 `rules`，失败消息给出实际数量。
- `rules` 元素不是 map 时中断渲染并指出 `rules[<index>]`。
- 子模板返回非法 YAML 时中断渲染并指出 `rules[<index>]`。
- 输出不含 `successPolicy` 父键、`apiVersion` 或 `kind`。
- 上下文额外提供无关键时不中断，输出不含该键。

## 开放问题

- 无。
