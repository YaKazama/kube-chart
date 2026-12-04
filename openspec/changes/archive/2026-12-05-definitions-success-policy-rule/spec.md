---
updated_at: "2026-12-04T17:34:19Z"
---

# definitions.successPolicyRule 规格

## Purpose

新增共享结构能力 `definitions.successPolicyRule`，把单个 `SuccessPolicyRule` 原生 map 渲染为 `batch/v1` 的字段片段：`succeededCount` 为正整数，`succeededIndexes` 按轻量索引区间格式校验并受 `completions` 上界约束，两者至少提供其一。

## ADDED Requirements

### Requirement: `definitions.successPolicyRule` 字段渲染

系统 MUST 按官方字段顺序渲染实际生效的字段：`succeededCount`、`succeededIndexes`。

- 上下文 MUST 为原生 map；本能力 MUST NOT 解析字符串简写。
- 两个字段均为可选，但 MUST 至少提供一个；当 `succeededCount` 没有有效取值且 `succeededIndexes` 没有有效取值时 MUST 中断渲染。
- 未提供或取值无效的字段 MUST NOT 出现在输出中。
- `succeededCount` MUST 以 integer 输出；`succeededIndexes` MUST 以带引号字符串输出，避免 `0` 等文本被解析为 YAML 整数。
- 输出 MUST NOT 包含 `successPolicy`、`rules` 等父级键，也 MUST NOT 包含 `apiVersion`、`kind` 或 `completions`。
- 除 `succeededCount`、`succeededIndexes`、`completions` 及其同级别名以外的输入键 MUST 被静默忽略，且 MUST NOT 导致中断。

#### Scenario: 只提供 succeededCount

- **WHEN** 仅提供 `succeededCount` 为 `3`
- **THEN** 渲染成功，输出只含 `succeededCount: 3`

#### Scenario: 只提供 succeededIndexes

- **WHEN** 仅提供 `succeededIndexes` 为 `0,2-4`
- **THEN** 渲染成功，输出只含带引号的 `succeededIndexes`

#### Scenario: 两字段齐全顺序

- **WHEN** 两个字段均合法
- **THEN** 输出顺序为 `succeededCount`、`succeededIndexes`

#### Scenario: 两者均缺失

- **WHEN** 上下文不含 `succeededCount` 与 `succeededIndexes`
- **THEN** 渲染中断并指出至少需要其中一个字段

#### Scenario: 仅提供空的 succeededCount

- **WHEN** 上下文只含 `succeededCount` 且值为 `""`
- **THEN** 渲染中断并指出至少需要其中一个字段

#### Scenario: 仅提供空的 succeededIndexes

- **WHEN** 上下文只含 `succeededIndexes` 且值为 `""`
- **THEN** 渲染中断并指出至少需要其中一个字段

#### Scenario: 无关键被忽略

- **WHEN** 上下文额外包含 `foo`
- **THEN** 渲染不中断，输出不含 `foo`

#### Scenario: 不输出控制键

- **WHEN** 任一有效输入渲染成功
- **THEN** 输出不含 `completions`、`successPolicy`、`rules`、`apiVersion` 或 `kind`

### Requirement: `succeededCount` 取值边界

系统 MUST 把 `succeededCount` 渲染为正整数。

- `succeededCount` 缺失、为 `null` 或为空时 MUST NOT 输出该字段。
- 取值 MUST 接受原生整数（`int`、`int64`）、整数值 `float64`、纯十进制整数字符串与仅含首尾空白的整数字符串。
- 取值 MUST 大于 0；`0`、负数、小数或非整数文本 MUST 中断渲染。
- 该判定 MUST 独立于 `succeededIndexes`，不依赖后者是否存在。
- 取值与范围失败 MUST 由委托公共模板产生，其失败消息 MUST 保留委托模板自身的前缀。

#### Scenario: 正整数

- **WHEN** `succeededCount` 为 `1`（原生整数）或 `3`
- **THEN** 渲染成功并以 integer 输出

#### Scenario: 整数值浮点

- **WHEN** `succeededCount` 为 `3.0`
- **THEN** 渲染成功，输出 `3`

#### Scenario: 带首尾空白的整数字符串

- **WHEN** `succeededCount` 为 `" 3 "`
- **THEN** 渲染成功，输出 `3`

#### Scenario: 整数字符串

- **WHEN** `succeededCount` 为 `"3"`
- **THEN** 渲染成功，输出 `3`

#### Scenario: 零

- **WHEN** `succeededCount` 为 `0` 或 `"0"`
- **THEN** 渲染中断

#### Scenario: 负数或小数

- **WHEN** `succeededCount` 为 `-1`、`1.5` 或 `"1.5"`
- **THEN** 渲染中断

### Requirement: `succeededIndexes` 格式校验

系统 MUST 对 `succeededIndexes` 执行轻量格式校验。

- `succeededIndexes` 缺失、为 `null`、为空字符串或只含空白时 MUST NOT 输出该字段。
- `succeededIndexes` 不是字符串标量时 MUST 由标量解码能力中断，并保留其自身前缀。
- 内容 MUST 只由非负整数、连字符 `-` 和逗号 `,` 组成，MUST NOT 包含任何内部空白字符。
- 内容 MUST 按逗号分隔为若干段，每段 MUST 为一个非负整数或形如 `a-b` 的区间；段数为空、段内为空或区间段数超过 2 时 MUST 中断渲染。
- 区间 `a-b` MUST 满足 `a <= b`；不满足时 MUST 中断渲染。
- 本能力 MUST NOT 规范化索引文本，输出 MUST 保持 YAML 解码后的原始内容。

#### Scenario: 合法区间列表

- **WHEN** `succeededIndexes` 为 `0,2-4` 或 `0` 或 `3-3`
- **THEN** 渲染成功并以带引号字符串输出原始内容

#### Scenario: 非字符串标量

- **WHEN** `succeededIndexes` 为未加引号的 `0`，因此被 YAML 解码为整数
- **THEN** 渲染中断，失败消息由标量解码能力产生

#### Scenario: 空字符串

- **WHEN** 上下文只含 `succeededIndexes` 且值为 `""` 或 `"   "`
- **THEN** 渲染中断并指出至少需要其中一个字段

#### Scenario: 含空白

- **WHEN** `succeededCount` 同时提供，且 `succeededIndexes` 为 `"0, 2-4"`
- **THEN** 渲染中断并指出 `succeededIndexes`

#### Scenario: 含非法字符

- **WHEN** `succeededIndexes` 为 `"0;2"`、`"a"` 或 `"+1"`
- **THEN** 渲染中断并指出 `succeededIndexes`

#### Scenario: 空段

- **WHEN** `succeededIndexes` 为 `"0,,2"` 或 `"0,"`
- **THEN** 渲染中断并指出 `succeededIndexes`

#### Scenario: 区间倒置

- **WHEN** `succeededIndexes` 为 `"5-2"`
- **THEN** 渲染中断并指出 `succeededIndexes`

#### Scenario: 区间段数异常

- **WHEN** `succeededIndexes` 为 `"1-2-3"` 或 `"-1"`
- **THEN** 渲染中断并指出 `succeededIndexes`

### Requirement: `succeededIndexes` 索引上界

系统 MUST 要求 `succeededIndexes` 解析出的每个索引小于 `completions`。

- 上界取值 MUST 来自上下文中的 `completions`；该值未提供时 MUST 按 `1` 处理，此时唯一合法索引为 `0`。
- 任一索引大于或等于上界时 MUST 中断渲染并指出 `succeededIndexes`。
- `completions` 为 `0` 时 MUST 不存在合法索引，任何 `succeededIndexes` 均中断渲染。
- `completions` MUST NOT 出现在输出中。

#### Scenario: 索引在上界内

- **WHEN** `completions` 为 `3` 且 `succeededIndexes` 为 `0,2`
- **THEN** 渲染成功

#### Scenario: 索引等于上界

- **WHEN** `completions` 为 `3` 且 `succeededIndexes` 含 `3` 或区间上端为 `3`
- **THEN** 渲染中断并指出 `succeededIndexes`

#### Scenario: 未提供 completions

- **WHEN** 上下文不含 `completions` 且 `succeededIndexes` 为 `0`
- **THEN** 渲染成功

#### Scenario: 未提供 completions 且索引越界

- **WHEN** 上下文不含 `completions` 且 `succeededIndexes` 为 `1`
- **THEN** 渲染中断并指出 `succeededIndexes`

#### Scenario: completions 为零

- **WHEN** `completions` 为 `0` 且 `succeededIndexes` 为 `0`
- **THEN** 渲染中断并指出 `succeededIndexes`

### Requirement: `succeededCount` 与 `succeededIndexes` 数量关系

系统 MUST 在两者同时提供时要求 `succeededCount` 不大于 `succeededIndexes` 解析出的有效索引总数。

- 有效索引总数 MUST 按去重后的集合大小计算；区间重叠时 MUST NOT 重复计数，例如 `0-2,1-3` 的总数 MUST 为 `4`。
- `succeededCount` 大于该总数时 MUST 中断渲染并指出 `succeededCount`。
- 仅提供其中一个字段时 MUST NOT 执行该比较。

#### Scenario: 相等

- **WHEN** `succeededIndexes` 为 `0-2` 且 `succeededCount` 为 `3`
- **THEN** 渲染成功

#### Scenario: 小于总数

- **WHEN** `succeededIndexes` 为 `0-4` 且 `succeededCount` 为 `2`
- **THEN** 渲染成功

#### Scenario: 大于总数

- **WHEN** `succeededIndexes` 为 `0-2` 且 `succeededCount` 为 `4`
- **THEN** 渲染中断并指出 `succeededCount`

#### Scenario: 重叠区间去重计数

- **WHEN** `succeededIndexes` 为 `0-2,1-3` 且 `succeededCount` 为 `4`
- **THEN** 渲染成功

#### Scenario: 重叠区间超出去重总数

- **WHEN** `succeededIndexes` 为 `0-2,1-3` 且 `succeededCount` 为 `5`
- **THEN** 渲染中断并指出 `succeededCount`

### Requirement: 校验顺序与失败消息归属

系统 MUST 按固定顺序校验并以本模板前缀报告自身失败。

- 校验顺序 MUST 为：字段存在性 → `succeededCount` 取值 → `succeededIndexes` 格式 → `succeededIndexes` 上界 → 跨字段数量比较。
- 同时存在多个非法项时，MUST 只报出该顺序中第一个失败的校验。
- 本能力主动产生的失败消息 MUST 使用 `[definitions.successPolicyRule]` 前缀并携带字段路径，覆盖「两字段均缺失」与全部 `succeededIndexes` 规则。
- 委托公共模板产生的失败 MUST 保留其自身前缀，且 MUST NOT 被包装或改写；`succeededCount` 的取值与范围失败属于该类别。

#### Scenario: 两者同时非法时先报 succeededCount

- **WHEN** `succeededCount` 为 `0` 且 `succeededIndexes` 为 `"5-2"`
- **THEN** 渲染中断，失败来自 `succeededCount` 的正整数范围校验，不含 `succeededIndexes` 相关消息

#### Scenario: 格式先于上界

- **WHEN** `succeededIndexes` 为 `"abc"` 且 `completions` 为 `1`
- **THEN** 失败消息以 `[definitions.successPolicyRule] succeededIndexes` 开头并说明格式非法

#### Scenario: 本层失败使用自身前缀

- **WHEN** `succeededIndexes` 区间倒置
- **THEN** 失败消息以 `[definitions.successPolicyRule] succeededIndexes` 开头

#### Scenario: 两字段均缺失使用自身前缀

- **WHEN** 上下文不含 `succeededCount` 与 `succeededIndexes`
- **THEN** 失败消息以 `[definitions.successPolicyRule]` 开头

## 非目标

- 不校验 `succeededIndexes` 与 `.spec.completions` 之外作业字段的语义关系。
- 不实现 Job 级别的 `successPolicy` 结构或 `SuccessPolicy` 之外的字段。
- 不新增或修改 `base.*` 基础模板。
- 不规范化 `succeededIndexes` 的文本形式，也不把区间展开后重新输出。
