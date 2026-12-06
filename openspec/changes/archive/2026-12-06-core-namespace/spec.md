---
updated_at: "2026-12-06T08:48:54Z"
---

# core.namespace 规格

## Purpose

为 library Chart 提供 `core.namespace` 命名模板，并约束 `definitions.objectMeta` 在 Namespace 资源上的 `namespace` 输出。

## ADDED Requirements

### Requirement: Namespace 名称解析

系统 MUST 在 `core.namespace` 中从 `name`、`fullname`、`namespace` 解析名称，按 `namespace` > `fullname` > `name` 取首个非空值，将其归一化为 `name` 后传给 `definitions.objectMeta`，且 MUST NOT 向 `definitions.objectMeta` 传递 `namespace`。

#### Scenario: namespace 优先

- **WHEN** 上下文同时提供 `namespace`、`fullname`、`name`
- **THEN** `core.namespace` 使用 `namespace` 的值作为 `metadata.name`

#### Scenario: fullname 回退

- **WHEN** `namespace` 缺失或为空，且 `fullname` 非空
- **THEN** `core.namespace` 使用 `fullname` 的值作为 `metadata.name`

#### Scenario: name 回退

- **WHEN** `namespace` 与 `fullname` 缺失或为空，且 `name` 非空
- **THEN** `core.namespace` 使用 `name` 的值作为 `metadata.name`

#### Scenario: 名称字段全部为空

- **WHEN** `name`、`fullname`、`namespace` 均缺失或为空
- **THEN** 渲染中断并报错

### Requirement: Namespace 名称校验

系统 MUST 在 `core.namespace` 中按 RFC 1123 DNS Label 校验解析后的名称：只允许小写字母、数字和中划线，首尾必须为字母或数字，长度不超过 63 字符。名称 MUST NOT 为 `default`，MUST NOT 以 `kube-` 开头；不满足时 MUST 中断渲染。

#### Scenario: 合法名称

- **WHEN** 解析后的名称为 `demo-ns` 或 `123-demo`
- **THEN** 渲染成功并输出该名称

#### Scenario: 保留名称

- **WHEN** 解析后的名称为 `default` 或以 `kube-` 开头
- **THEN** 渲染中断并报错

#### Scenario: 非法 RFC 1123 名称

- **WHEN** 解析后的名称不符合 RFC 1123 DNS Label，例如 `My-NS` 或 `bad_name`
- **THEN** 渲染中断并报错

### Requirement: Namespace 输出结构

系统 MUST 使 `core.namespace` 输出单个 `core/v1` Namespace YAML，包含 `apiVersion: v1`、`kind: Namespace` 与 `metadata`，MUST NOT 输出 `spec` 或 `status`。`metadata` MUST 由 `definitions.objectMeta` 渲染；除名称字段外的其他 metadata 字段 MUST 原样传给 `definitions.objectMeta`。

#### Scenario: 输出字段

- **WHEN** 使用合法名称调用 `core.namespace`
- **THEN** 输出包含 `apiVersion: v1`、`kind: Namespace` 与 `metadata.name`，不包含 `spec` 与 `status`

#### Scenario: 其他 metadata 字段透传

- **WHEN** 上下文提供 `labels` 或 `annotations`
- **THEN** 输出保留对应的 metadata 字段

## MODIFIED Requirements

### Requirement: Namespace 资源的 ObjectMeta 边界

系统 MUST 在 `definitions.objectMeta` 处理 Namespace 资源时忽略 `namespace` 字段并不输出 `metadata.namespace`；其他资源类型的 `namespace` 输出行为 MUST 保持不变。

#### Scenario: Namespace 不输出 namespace

- **WHEN** `definitions.objectMeta` 处理资源类型为 Namespace 且上下文包含 `namespace`
- **THEN** 输出不含 `namespace` 字段

#### Scenario: 其他资源保持原行为

- **WHEN** `definitions.objectMeta` 处理非 Namespace 资源且上下文包含 `namespace`
- **THEN** 输出仍包含 `namespace` 字段

## 非目标

- 不处理 Namespace 的 `spec` 与 `status`。
- 不改变其他资源经由 `definitions.objectMeta` 的 `namespace` 渲染行为。
