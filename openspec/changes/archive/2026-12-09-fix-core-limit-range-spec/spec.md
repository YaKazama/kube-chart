---
updated_at: "2026-12-09T10:13:00Z"
---

# 修复 core.limitRange 的 spec 处理规格

## Purpose

为库 Chart 的 `core.limitRange` 定义扁平上下文的 `spec` 委托契约，使其与仓库既有 12 个顶层资源模板的 spec 处理保持一致。

## ADDED Requirements

### Requirement: core.limitRange 扁平输入与 spec 委托

`core.limitRange` MUST 接受扁平上下文：metadata 字段与 `limits` 同处根上下文或 `.Context`，不要求也不读取名为 `spec` 的嵌套键。

`spec` MUST 由命名模板 `core.limitRangeSpec` 渲染，调用上下文 MUST 为传入的 `.` 本身，使 `.Context`、`.Values` 与 `.Values.global` 的取值链对该子模板可用。

`core.limitRangeSpec` 的返回值 MUST 经 YAML 恢复后再输出：恢复失败时 MUST 以 `[core.limitRange] spec: core.limitRangeSpec returned invalid YAML` 中断；恢复结果为空时 MUST 以 `[core.limitRange] spec: core.limitRangeSpec returned empty output` 中断。

#### Scenario: 根上下文提供 limits

- **WHEN** 调用上下文含 `name` 与非空 `limits` 数组
- **THEN** `spec` 输出该 `limits`，且顶层输出 `apiVersion`、`kind`、`metadata`、`spec` 四项

#### Scenario: limits 经 .Context 提供

- **WHEN** `limits` 仅存在于 `.Context` 中，根上下文只提供 metadata 字段
- **THEN** `spec` 输出 `.Context` 中的 `limits`

#### Scenario: limits 经 .Values 提供

- **WHEN** `limits` 仅存在于 `.Values` 中，根上下文只提供 metadata 字段
- **THEN** `spec` 输出 `.Values` 中的 `limits`

#### Scenario: 仅提供嵌套 spec 键

- **WHEN** 调用上下文把 `limits` 放在名为 `spec` 的键下，根上下文与 `.Context` 均无 `limits`
- **THEN** 渲染中断，因为 `limits` 按扁平上下文必填且缺失

#### Scenario: 子模板输出非法 YAML

- **WHEN** `core.limitRangeSpec` 返回无法恢复为 map 的内容
- **THEN** 渲染以 `[core.limitRange] spec: core.limitRangeSpec returned invalid YAML` 中断

#### Scenario: 子模板输出为空

- **WHEN** `core.limitRangeSpec` 返回空输出
- **THEN** 渲染以 `[core.limitRange] spec: core.limitRangeSpec returned empty output` 中断

### Requirement: core.limitRange 输出结构不变

系统 MUST 继续渲染单个 `v1/LimitRange`，字段顺序 MUST 为 `apiVersion`、`kind`、`metadata`、`spec`，`apiVersion` 固定为 `v1`，`kind` 固定为 `LimitRange`。系统 MUST NOT 输出 `status`、文档分隔符或其他资源。

除输入形态与 `spec` 相关失败消息外，渲染结果 MUST 与修复前等价。

#### Scenario: 输出字段与顺序

- **WHEN** 输入合法
- **THEN** 输出依次为 `apiVersion: "v1"`、`kind: "LimitRange"`、`metadata`、`spec`，不含 `status` 与 `---`

## 非目标

- 不调整 `LimitRangeItem` 的字段渲染规则与 `core.limitRangeSpec` 的实现。
- 不新增 LimitRange 字段或默认值。
- 不修复 `limits` 缺失时由 `base.get` 产生的消息前缀。
- 不调整 `metadata` 段的失败消息文本。
