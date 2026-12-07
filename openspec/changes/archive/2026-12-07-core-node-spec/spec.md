---
updated_at: "2026-12-07T10:43:15Z"
---

# core.nodeSpec 节点规格渲染规格

## Purpose

`core.nodeSpec` 渲染 Kubernetes Node 的 NodeSpec 字段片段，供 `core.node` 嵌入 `spec` 键。

## ADDED Requirements

### Requirement: NodeSpec 字段顺序与可选性

系统 MUST 从父模板透传的上下文读取字段（同级 `<字段>Alias` 优先于规范键），并按 `podCIDR`、`podCIDRs`、`providerID`、`taints`、`unschedulable` 的固定顺序输出 NodeSpec 字段片段；所有字段可选，只有生效字段才输出，字段缺失、null 与字段类型的空值（空字符串、空数组、空对象）不产生输出。

#### Scenario: 仅提供部分字段

- **WHEN** 上下文只提供 `podCIDR`
- **THEN** 输出只包含 `podCIDR` 一个字段，不出现其他字段

#### Scenario: 提供全部字段

- **WHEN** 上下文提供五个字段且值均非空
- **THEN** 输出按 `podCIDR` → `podCIDRs` → `providerID` → `taints` → `unschedulable` 顺序排列

#### Scenario: 所有字段未提供

- **WHEN** 上下文不包含任何 NodeSpec 字段
- **THEN** 输出空内容，不中断渲染

#### Scenario: 空值按未提供处理

- **WHEN** 某字段的值为该字段类型的空值（如字符串字段为空字符串、数组字段为空数组、对象元素为空对象）
- **THEN** 该字段或元素不出现在输出中

### Requirement: 不支持的字段

系统 MUST 忽略 `configSource` 与 `externalID`；NodeSpec 定义之外的其他输入字段静默忽略。

#### Scenario: 提供已排除字段

- **WHEN** 上下文提供 `configSource` 或 `externalID`
- **THEN** 输出不包含这两个键，也不因此中断

### Requirement: 字符串字段

系统 MUST 把 `podCIDR` 与 `providerID` 按 string 字段输出；非 string 值中断渲染。

#### Scenario: 输出字符串字段

- **WHEN** `podCIDR` 与 `providerID` 均为非空字符串
- **THEN** 两个字段按定义顺序以 YAML 字符串输出

#### Scenario: 字符串字段类型非法

- **WHEN** `podCIDR` 或 `providerID` 不是字符串
- **THEN** 渲染中断

### Requirement: podCIDRs 字符串数组

系统 MUST 把 `podCIDRs` 按 string array 处理：先逐元素校验 string 类型；每个元素按逗号拆分为多个条目，条目去除首尾空白后剔除空值并去重，按首次出现顺序输出；去重后超过 2 个条目中断渲染。非数组输入或非 string 元素中断渲染；最终为空时不输出 `podCIDRs`。

#### Scenario: 剔除空元素

- **WHEN** `podCIDRs` 为 `["10.0.0.0/24", "", "fd00::/64"]`
- **THEN** 输出 `10.0.0.0/24` 与 `fd00::/64`，顺序与输入一致

#### Scenario: 逗号拆分与去空白

- **WHEN** `podCIDRs` 为 `[" 10.0.0.0/24 , fd00::/64 "]`
- **THEN** 输出 `10.0.0.0/24` 与 `fd00::/64`

#### Scenario: 去重

- **WHEN** `podCIDRs` 含重复条目
- **THEN** 只输出首次出现的条目

#### Scenario: 空数组或全部为空元素

- **WHEN** `podCIDRs` 为空数组，或剔除空条目后为空
- **THEN** 不输出 `podCIDRs`

#### Scenario: 超过 2 个条目

- **WHEN** 去重后仍超过 2 个条目
- **THEN** 渲染中断

#### Scenario: 非 string 元素

- **WHEN** `podCIDRs` 含非 string 元素
- **THEN** 渲染中断

#### Scenario: 非数组输入

- **WHEN** `podCIDRs` 不是数组
- **THEN** 渲染中断

### Requirement: taints 委托、去空与去重

系统 MUST 逐项把 `taints` 元素委托 `definitions.taint` 渲染；渲染结果为空内容的项丢弃，其余保留首次出现的等价项后按输入顺序以 Taint array 输出，等价判定为完整结构相等。非数组输入或非对象元素中断渲染；`definitions.taint` 返回非法 YAML 时中断渲染。

#### Scenario: 去重与去空

- **WHEN** `taints` 含两个结构相同的元素和一个渲染结果为空内容的元素
- **THEN** 输出只保留一个该元素，空渲染项不出现

#### Scenario: 非对象元素

- **WHEN** `taints` 含非对象元素
- **THEN** 渲染中断

#### Scenario: 依赖输出非法

- **WHEN** `definitions.taint` 返回非法 YAML
- **THEN** 渲染中断

### Requirement: unschedulable 布尔

系统 MUST 把 `unschedulable` 按 boolean 处理：接受 bool 或 `true`/`false` 字面量，显式 `false` 同样输出；其他值中断渲染。

#### Scenario: 显式 false

- **WHEN** `unschedulable` 为 `false`
- **THEN** 输出 `unschedulable: false`

#### Scenario: 非法布尔

- **WHEN** `unschedulable` 不是 bool 或 `true`/`false` 字面量
- **THEN** 渲染中断

## 非目标

- 不处理 `configSource`、`externalID` 的字段语义。
- 不创建或实现 `definitions.taint`。
- 不输出 `spec` 父键、`apiVersion`、`kind`、`metadata` 或 `status`。
- 不校验 `podCIDR`、`podCIDRs`、`providerID` 的 CIDR 或 providerID 格式。
- 不修改 `core.node`。
