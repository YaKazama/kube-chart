---
updated_at: "2026-12-04T17:06:35Z"
---

# definitions.successPolicy 规格

## Purpose

新增共享结构能力 `definitions.successPolicy`，把单个 `SuccessPolicy` 原生 map 渲染为 `batch/v1` 的字段片段：只输出 `rules`，`rules` 必填、为 1 至 20 个 `SuccessPolicyRule` 元素，逐项委托 `definitions.successPolicyRule` 渲染。

## ADDED Requirements

### Requirement: `definitions.successPolicy` 字段渲染

系统 MUST 按官方字段顺序渲染实际生效的字段，且唯一字段为 `rules`。

- 上下文 MUST 为原生 map；本能力 MUST NOT 解析字符串简写。
- `rules` 为必填字段，输出 MUST 恒含 `rules`。
- 输出 MUST NOT 包含 `successPolicy` 父级键，也 MUST NOT 包含 `apiVersion` 或 `kind`。
- 除 `rules` 及其同级别名以外的输入键 MUST 被静默忽略，且 MUST NOT 导致中断。
- 同级 `rulesAlias` MUST 按取值能力的默认识别规则生效。

#### Scenario: 单元素渲染

- **WHEN** `rules` 提供 1 个合法 map 元素
- **THEN** 渲染成功，输出只含 `rules` 且含 1 项

#### Scenario: 多元素保持顺序

- **WHEN** `rules` 提供 3 个合法 map 元素
- **THEN** 渲染成功，输出顺序与输入一致

#### Scenario: 无关键被忽略

- **WHEN** 上下文额外包含 `foo`
- **THEN** 渲染不中断，输出不含 `foo`

#### Scenario: 不输出父级键

- **WHEN** 任一有效输入渲染成功
- **THEN** 输出不含 `successPolicy`、`apiVersion` 或 `kind`

### Requirement: `rules` 取值与数量边界

系统 MUST 把 `rules` 作为必填的 array 渲染，元素数量 MUST 为 1 至 20。

- `rules` 缺失、为 `null` 或为空数组时 MUST 中断渲染并指出 `rules`。
- `rules` 不是 array 时 MUST 中断渲染并指出 `rules`。
- 元素数量超过 20 时 MUST 中断渲染，失败消息 MUST 给出实际数量。
- 元素数量为 1 与 20 时 MUST 渲染成功。

#### Scenario: 缺失

- **WHEN** 上下文不含 `rules`
- **THEN** 渲染中断并指出 `rules`

#### Scenario: null

- **WHEN** `rules` 为 `null`
- **THEN** 渲染中断并指出 `rules`

#### Scenario: 空数组

- **WHEN** `rules` 为 `[]`
- **THEN** 渲染中断并指出 `rules`

#### Scenario: 非数组类型

- **WHEN** `rules` 为 string 或 map
- **THEN** 渲染中断并指出 `rules`

#### Scenario: 上限内通过

- **WHEN** `rules` 提供 20 个合法元素
- **THEN** 渲染成功

#### Scenario: 超过上限

- **WHEN** `rules` 提供 21 个元素
- **THEN** 渲染中断，失败消息含数量 `21`

### Requirement: `rules` 元素类型与逐项委托

系统 MUST 按输入顺序逐项委托 `definitions.successPolicyRule`。

- 每个元素 MUST 为 map；不是 map 时 MUST 中断渲染并指出 `rules[<index>]`，`<index>` MUST 为 0 起始下标。
- 每个元素 MUST 以自身为上下文委托，MUST NOT 包装、拆分或重排。
- 委托结果 MUST 为可解析 YAML；不可解析时 MUST 中断渲染并指出 `rules[<index>]`。
- 委托失败 MUST NOT 被跳过或降级为空项。
- 本能力 MUST NOT 判断委托结果的内容是否为空。

#### Scenario: 元素不是 map

- **WHEN** `rules` 某元素为 string 或 array
- **THEN** 渲染中断并指出 `rules[<index>]`

#### Scenario: 委托结果非法 YAML

- **WHEN** `definitions.successPolicyRule` 返回不可解析内容
- **THEN** 渲染中断并指出 `rules[<index>]`

#### Scenario: 委托结果为空内容

- **WHEN** `definitions.successPolicyRule` 返回空内容
- **THEN** 本能力不因空内容中断，交由该子模板的契约决定

### Requirement: 输出范围与失败消息归属

系统 MUST 只输出 `rules` 一个官方字段。

- 本能力主动产生的失败消息 MUST 使用 `[definitions.successPolicy]` 前缀并携带 `rules` 或 `rules[<index>]` 路径。
- `definitions.successPolicyRule` 自身的失败消息 MUST 保持其自身前缀，且 MUST NOT 被包装或改写。
- 必填取值失败 MUST 保留取值能力自身的前缀。

#### Scenario: 本层失败使用自身前缀

- **WHEN** `rules` 元素不是 map
- **THEN** 失败消息以 `[definitions.successPolicy] rules[` 开头

#### Scenario: 子模板失败保留自身前缀

- **WHEN** `definitions.successPolicyRule` 自身中断
- **THEN** 失败消息保留该子模板的前缀

#### Scenario: 取值失败保留公共前缀

- **WHEN** `rules` 缺失、为 `null` 或为空数组
- **THEN** 失败消息保留必填取值能力的前缀并指出 `rules`

## 非目标

- 不实现 `definitions.successPolicyRule`，该子模板仅以名称出现。
- 不实现 `SuccessPolicyRule` 的 `succeededIndexes`、`succeededCount` 字段校验。
- 不修改 `batch.jobSpec` 或其他资源模板。
- 不新增或修改 `base.*` 基础模板。
