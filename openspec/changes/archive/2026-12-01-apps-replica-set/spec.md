---
updated_at: "2026-12-01T13:45:16Z"
---

# ReplicaSet 与 DaemonSetSpec minReadySeconds 规格

## Purpose

新增 `apps.replicaSet` 与 `apps.replicaSetSpec`，按 Kubernetes `apps/v1` 语义渲染 ReplicaSet；同时统一 DaemonSet 的 `minReadySeconds` 零值处理。

## ADDED Requirements

### Requirement: ReplicaSet 资源渲染

`apps.replicaSet` MUST 直接读取调用方传入的 `.` 上下文，输出 `apiVersion`、`kind`、`metadata`、`spec`，且 MUST NOT 要求 `Context` 注入或输出 `status`、文档分隔符或其他资源。

`apiVersion` MUST 固定为 `apps/v1`，`kind` MUST 固定为 `ReplicaSet`。`metadata` MUST 复用现有 Deployment / DaemonSet 共用的 ObjectMeta 行为，资源注解取 `annotations`。`spec` MUST 由 `apps.replicaSetSpec` 使用同一上下文渲染，且结果 MUST 为非空 map。

`definitions.objectMeta` 返回无效 YAML 或空输出时 MUST 失败，失败消息前缀为 `[apps.replicaSet] metadata:`；`apps.replicaSetSpec` 返回无效 YAML 或空输出时 MUST 失败，失败消息前缀为 `[apps.replicaSet] spec:`。委托模板自身产生的失败保留其原有前缀。

#### Scenario: 最小 ReplicaSet 渲染

- **WHEN** 上下文包含 `name`、`selector`、`containers` 等最小合法字段
- **THEN** 输出依次包含 `apiVersion: "apps/v1"`、`kind: "ReplicaSet"`、`metadata` 与 `spec`，且不包含 `status`

#### Scenario: spec 无法生成

- **WHEN** 上下文缺少 `selector` 或 `template` 所需的合法字段
- **THEN** 渲染失败，错误来自 `apps.replicaSetSpec` 或其依赖，`apps.replicaSet` 不输出不完整资源

#### Scenario: 上下文直接透传

- **WHEN** 调用方仅使用 `.` 作为 `apps.replicaSet` 的上下文
- **THEN** `metadata` 与 `spec` 均从同一上下文渲染，不需要构造 `Context`

#### Scenario: metadata 无法生成

- **WHEN** `fullname` 与 `name` 均缺失或为空
- **THEN** 渲染失败并中断

### Requirement: ReplicaSetSpec 字段范围与顺序

`apps.replicaSetSpec` MUST 直接读取当前 map 上下文，并按官方字段顺序依次渲染 `minReadySeconds`、`replicas`、`selector`、`template`。MUST NOT 输出 `spec` 父键或 `status`；除 `template` 所需的 Pod 字段外，未列出的 ReplicaSetSpec 字段 MUST 静默忽略。

`minReadySeconds`、`replicas` 与 `selector` MUST 支持同级 `<字段>Alias`，取值优先级沿用现有 Deployment / DaemonSet 共用规则。

#### Scenario: 全字段按官方顺序渲染

- **WHEN** 上下文同时包含四个合法字段
- **THEN** 输出顺序为 `minReadySeconds`、`replicas`、`selector`、`template`

#### Scenario: 只渲染必填字段

- **WHEN** 上下文只包含 `selector` 与 `template` 所需字段
- **THEN** 输出只包含 `selector` 与 `template`，且 `selector` 在前

#### Scenario: 未知字段静默忽略

- **WHEN** 上下文包含 `status` 或其他未列出的键
- **THEN** 输出不包含这些键，也不失败

### Requirement: ReplicaSetSpec minReadySeconds 取值

`apps.replicaSetSpec` MUST 接受 `minReadySeconds` 为整数或纯十进制整数字符串。

- 缺失、`null`、空字符串或显式 `0` 时 MUST 不渲染该字段，且 MUST NOT 失败。
- 正值 MUST 渲染；取值范围 MUST 为 `0..2147483647`。
- 负数、超过 `2147483647` 的整数、小数、布尔、数组、map 与非整数字符串 MUST 失败并中断渲染。
- 本模板主动产生的失败消息 MUST 使用 `[apps.replicaSetSpec]` 前缀；委托公共模板产生的失败保留其自身前缀。

#### Scenario: 显式 0 省略

- **WHEN** `minReadySeconds` 为 `0` 或 `"0"`
- **THEN** 输出不包含 `minReadySeconds`，不失败

#### Scenario: 正值渲染

- **WHEN** `minReadySeconds` 为 `30` 或 `"30"`
- **THEN** 输出包含 `minReadySeconds: 30`

#### Scenario: 缺失或空值省略

- **WHEN** `minReadySeconds` 缺失、为 `null` 或为空字符串
- **THEN** 输出不包含 `minReadySeconds`，不失败

#### Scenario: 非法取值中断

- **WHEN** `minReadySeconds` 为负数、`2147483648`、`"1.5"`、布尔值、数组或 map
- **THEN** 渲染失败并中断

### Requirement: ReplicaSetSpec replicas 取值

`apps.replicaSetSpec` MUST 接受 `replicas` 为整数或纯十进制整数字符串。

- 缺失、`null` 或空字符串时 MUST 不渲染该字段，且 MUST NOT 失败，由 Kubernetes API 默认值 `1` 生效。
- 显式 `0` MUST 渲染为 `replicas: 0`。
- 取值范围 MUST 为 `0..2147483647`。
- 负数、超过 `2147483647` 的整数、小数、布尔、数组与非整数字符串 MUST 失败并中断渲染。
- 本模板主动产生的失败消息 MUST 使用 `[apps.replicaSetSpec]` 前缀；委托公共模板产生的失败保留其自身前缀。

#### Scenario: 显式 0 保留

- **WHEN** `replicas` 为 `0` 或 `"0"`
- **THEN** 输出包含 `replicas: 0`

#### Scenario: 缺失时省略

- **WHEN** `replicas` 缺失、为 `null` 或为空字符串
- **THEN** 输出不包含 `replicas`，不失败

#### Scenario: 整数字符串渲染

- **WHEN** `replicas` 为 `"3"`
- **THEN** 输出包含 `replicas: 3`

#### Scenario: 非法取值中断

- **WHEN** `replicas` 为负数、`2147483648`、`"1.5"`、布尔值或数组
- **THEN** 渲染失败并中断

### Requirement: ReplicaSetSpec selector 渲染

`apps.replicaSetSpec` MUST 将 `selector` 作为必填字段处理。缺失、`null` 或非 map 输入 MUST 失败并中断渲染。`selector` MUST 只读取 `matchLabels`、`matchExpressions`、`matchLabelsAlias` 与 `matchExpressionsAlias`，其他键 MUST 静默忽略。

`selector.matchLabels` MUST 与基础标签合并，用户提供的同名标签 MUST 优先；合并后的 `matchLabels` 仍为空时 MUST 失败。`matchExpressions` MUST 支持现有 Deployment / DaemonSet 的字符串简写与原生对象形态。`selector` MUST 委托 `definitions.labelSelector` 渲染；该依赖返回无效 YAML 或空输出时 MUST 失败。

#### Scenario: 标签合并

- **WHEN** `selector.matchLabels` 与基础标签包含同名键
- **THEN** 输出使用 `selector.matchLabels` 的值，其余基础标签保留

#### Scenario: selector 缺失中断

- **WHEN** `selector` 缺失或为 `null`
- **THEN** 渲染失败并中断，错误消息指出 `[apps.replicaSetSpec] selector:`

#### Scenario: selector 非 map 中断

- **WHEN** `selector` 为字符串、数组或其他非 map 值
- **THEN** 渲染失败并中断

#### Scenario: matchExpressions 简写

- **WHEN** `matchExpressions` 使用字符串简写或原生对象
- **THEN** 输出与现有 Deployment / DaemonSet 相同的 `matchExpressions` 结构

### Requirement: ReplicaSetSpec template 渲染

`apps.replicaSetSpec` MUST 使用同一上下文渲染 `template`，且 MUST 将其作为必填字段处理。Pod 字段直接位于当前上下文，不需要 `template`、`spec` 或 `metadata` 外层包装。

`template` MUST 委托现有 PodTemplateSpec 渲染行为；依赖返回无效 YAML 或空输出时 MUST 失败并中断渲染。`template.metadata` MUST 复用现有 `podAnnotations` 与标签规则；`template` 内的容器、卷、亲和性等字段 MUST 沿用 Deployment / DaemonSet 的现有处理方式。

#### Scenario: 最小 PodTemplate 渲染

- **WHEN** 上下文包含合法的容器、标签等 Pod 字段
- **THEN** 输出包含 `template.metadata` 与 `template.spec`，且不包含 `template.template` 包装

#### Scenario: template 输出为空中断

- **WHEN** PodTemplateSpec 渲染结果为空
- **THEN** 渲染失败并中断，错误消息指出 `[apps.replicaSetSpec] template:`

#### Scenario: template 输出无效中断

- **WHEN** PodTemplateSpec 渲染返回无效 YAML
- **THEN** 渲染失败并中断

## MODIFIED Requirements

### Requirement: DaemonSetSpec minReadySeconds 取值

`apps.daemonSetSpec` MUST 接受 `minReadySeconds` 为整数或纯十进制整数字符串。

- 缺失、`null`、空字符串或显式 `0` 时 MUST 不渲染该字段，且 MUST NOT 失败。
- 正值 MUST 渲染；取值范围 MUST 为 `0..2147483647`。
- 负数、超过 `2147483647` 的整数、小数、布尔、数组与非整数字符串 MUST 失败并中断渲染。
- 本模板主动产生的失败消息 MUST 使用 `[apps.daemonSetSpec]` 前缀；委托公共模板产生的失败保留其自身前缀。
- `apps.daemonSetSpec` 的其他字段行为 MUST 保持不变。

#### Scenario: 显式 0 省略

- **WHEN** `minReadySeconds` 为 `0` 或 `"0"`
- **THEN** 输出不包含 `minReadySeconds`，不失败

#### Scenario: 正值渲染

- **WHEN** `minReadySeconds` 为 `30` 或 `"30"`
- **THEN** 输出包含 `minReadySeconds: 30`

#### Scenario: 缺失或空值省略

- **WHEN** `minReadySeconds` 缺失、为 `null` 或为空字符串
- **THEN** 输出不包含 `minReadySeconds`，不失败

#### Scenario: 非法取值中断

- **WHEN** `minReadySeconds` 为负数、`2147483648`、`"1.5"`、布尔值或数组
- **THEN** 渲染失败并中断

## 非目标

- 不修改 values、Schema、examples 或用户文档。
- 不输出 `status`，不处理 `ReplicaSetStatus` 或 `ReplicaSetList`。
- 不改变 `apps.deployment`、`apps.daemonSet` 的资源骨架及 `apps.daemonSetSpec` 除 `minReadySeconds` 外的字段行为。
