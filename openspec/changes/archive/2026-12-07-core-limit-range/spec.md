---
updated_at: "2026-12-06T17:38:46Z"
---

# 新增 core.limitRange 模板规格

## Purpose

为 library Chart 提供 Kubernetes `core/v1` `LimitRange` 的渲染能力，覆盖顶层资源、`spec` 与 `spec.limits[]` 三个层级。

## ADDED Requirements

### Requirement: core.limitRange 顶层结构

系统 MUST 按 `apiVersion`、`kind`、`metadata`、`spec` 的官方文档顺序渲染 `core/v1` `LimitRange`，固定输出 `apiVersion: v1` 与 `kind: LimitRange`；metadata 字段从根上下文读取，`spec` 从嵌套 `spec` 读取。

#### Scenario: 最小有效输入

- **WHEN** 调用方在根上下文提供非空 `name` 与非空 `spec`
- **THEN** 输出包含 `apiVersion`、`kind`、`metadata`、`spec` 的 `LimitRange`，字段顺序与官方文档一致

#### Scenario: 名称字段缺失

- **WHEN** 根上下文未提供 `name`、`fullname` 或 `generateName`
- **THEN** 中断渲染并报告名称必填

#### Scenario: spec 缺失或为空

- **WHEN** `spec` 缺失或为空
- **THEN** 中断渲染并报告 `spec` 必填

#### Scenario: spec 不是 object

- **WHEN** `spec` 不是 object
- **THEN** 中断渲染并报告类型错误

### Requirement: core.limitRangeSpec limits 渲染

系统 MUST 将 `spec.limits` 视为必填数组，逐项委托 `definitions.limitRangeItem` 渲染；渲染结果按整体内容去重并保留首次出现顺序。

#### Scenario: 多个 limits 项

- **WHEN** `limits` 包含多个互不相同的 map 元素
- **THEN** 按输入顺序输出每个元素，且最终 `limits` 非空

#### Scenario: 重复 limits 项

- **WHEN** `limits` 包含渲染结果完全相同的多个 map 元素，包括 `type` 仅大小写不同的情况
- **THEN** 只输出首次出现的元素，输出顺序保持不变

#### Scenario: limits 缺失、为空或最终为空

- **WHEN** `limits` 缺失、为空数组，或渲染后没有任何有效项
- **THEN** 中断渲染

#### Scenario: limits 不是数组

- **WHEN** `limits` 不是数组
- **THEN** 中断渲染并报告类型错误

#### Scenario: limits 元素不是 map

- **WHEN** `limits` 中任一元素不是 map
- **THEN** 中断渲染并报告该元素的索引

### Requirement: definitions.limitRangeItem type 校验

系统 MUST 将 `type` 视为必填字符串，仅接受 `Container`、`Pod`、`PersistentVolumeClaim` 三种 Kubernetes 官方值；输入大小写不敏感，输出使用官方拼写。

#### Scenario: 合法 type

- **WHEN** `type` 为三种官方值的任意大小写形式
- **THEN** 输出归一化后的官方拼写

#### Scenario: type 缺失或为空

- **WHEN** `type` 缺失或为空
- **THEN** 中断渲染并报告必填

#### Scenario: 非法 type

- **WHEN** `type` 不属于三种官方值
- **THEN** 中断渲染并给出合法范围

### Requirement: definitions.limitRangeItem 资源字段

系统 MUST 按 `default`、`defaultRequest`、`max`、`maxLimitRequestRatio`、`min`、`type` 的官方文档顺序渲染，只输出这六个官方字段；官方字段及其同级别名以外的入参键静默忽略。

#### Scenario: 官方字段与顺序

- **WHEN** 元素包含多个官方字段
- **THEN** 输出顺序固定为 `default`、`defaultRequest`、`max`、`maxLimitRequestRatio`、`min`、`type`

#### Scenario: 未知字段

- **WHEN** 元素包含官方字段以外的键
- **THEN** 不输出该键，也不中断渲染

#### Scenario: 资源字段不是 object

- **WHEN** 任一资源字段不是 object
- **THEN** 中断渲染并报告字段名

### Requirement: definitions.limitRangeItem 资源键与数量

系统 MUST 在每个资源字段中支持 `cpu`、`memory`、`ephemeral-storage`、`storage` 与扩展资源键，并按资源类别归一化 Quantity；集合外的资源键静默忽略。

#### Scenario: 标准资源键

- **WHEN** 资源字段包含 `cpu`、`memory`、`ephemeral-storage` 或 `storage`
- **THEN** 分别按 CPU、内存、存储、存储规则归一化并输出

#### Scenario: 扩展资源键

- **WHEN** 资源键按 `/` 切分恰好为两段且两段非空
- **THEN** 按扩展资源规则（非负整数）归一化并输出

#### Scenario: 集合外的资源键

- **WHEN** 资源键不是标准键，且不满足恰好一个斜杠、两段非空的形态
- **THEN** 静默忽略该键

#### Scenario: 零值数量

- **WHEN** 资源值为对应类别可接受的零值（如 `0`，或 cpu 的 `0m`）
- **THEN** 仍输出该资源键，并按对应类别归一化

#### Scenario: 非法数量

- **WHEN** 资源值不符合对应类别的 Quantity 格式
- **THEN** 由 `base.quantity` 按对应类别中断渲染，失败消息包含非法值并保留其自身前缀

#### Scenario: 资源字段无有效键

- **WHEN** 某个资源字段的所有键都被忽略
- **THEN** 不输出该字段

## 非目标

- 不新增其他核心资源类型模板，不修改已有模板行为。
- 不涉及用户文档、values Schema 或样例更新。
- 不新增或修改资源名校验正则。
