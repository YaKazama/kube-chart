---
updated_at: "2026-11-29T15:57:17Z"
---

# 移除 definitions.nodeSelectorRequirement 空输入守卫规格

## MODIFIED Requirements

### Requirement: definitions.nodeSelectorRequirement 字段渲染

`definitions.nodeSelectorRequirement` MUST 把单个节点选择器需求渲染为可解析的 YAML 字段片段，按 key、operator、values 的顺序输出生效字段。

- 入参 MUST 为 map；非空 `<字段>Alias` MUST 优先于同名规范键。
- key、operator MUST 为非空字符串；非字符串输入或归一化后为空时 MUST 中断渲染。
- key MUST 按 YAML 标量语义解码后以带引号标量输出。
- operator MUST 为 DoesNotExist、Exists、Gt、In、Lt、NotIn 之一，大小写敏感。
- values MUST 为可选数组，元素 MUST 转为 string；非数组输入 MUST 中断渲染。
- In、NotIn MUST 使用非空 values；Gt、Lt MUST 使用恰好一个整数 values；Exists、DoesNotExist MUST 使用空 values 且不输出 values 字段。
- 空 map 入参 MUST 中断渲染，错误 MUST 为 `[base.get] 'key': required field is missing or empty`。

#### Scenario: 渲染 In 需求

- **WHEN** 入参为 `{key: kubernetes.io/os, operator: In, values: [linux]}`
- **THEN** 输出包含 key、operator、values 三个字段，values 逐项保留

#### Scenario: 渲染 Exists 需求

- **WHEN** 入参为 `{key: gpu, operator: Exists}`
- **THEN** 仅输出 key 与 operator

#### Scenario: 必填字段缺失

- **WHEN** 非空 map 缺少 key 或 operator，或对应值为空
- **THEN** 中断渲染，错误消息包含缺失字段名

#### Scenario: 空 map 入参

- **WHEN** 入参为空 map
- **THEN** 中断渲染，错误为 `[base.get] 'key': required field is missing or empty`

#### Scenario: operator 非合法枚举

- **WHEN** operator 不属于六个合法枚举
- **THEN** 中断渲染，错误消息包含 operator 字段与合法枚举范围

#### Scenario: values 违反 operator 约束

- **WHEN** In、NotIn 的 values 为空，或 Gt、Lt 的 values 不是恰好一个整数，或 Exists、DoesNotExist 的 values 非空
- **THEN** 中断渲染，错误消息包含 values 字段与对应原因

## 非目标

- 不新增字段、参数、默认值或空输入兼容路径。
- 不改变非空入参的取值、校验与渲染结果。
- 不输出 status 字段。
