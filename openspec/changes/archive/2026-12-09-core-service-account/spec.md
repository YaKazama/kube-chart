---
updated_at: "2026-12-09T08:57:41Z"
---

# 核心能力：ServiceAccount 规格

## Purpose

新增顶层模板 `core.serviceAccount`，把父 Chart 传入的上下文渲染为单个 core/v1 ServiceAccount 资源 YAML。

## ADDED Requirements

### Requirement: 资源标识与字段顺序

系统 MUST 固定输出 `apiVersion: "v1"` 和 `kind: "ServiceAccount"`，并将二者置于资源最前；其余生效字段 MUST 按 Kubernetes 官方字段顺序输出为 `automountServiceAccountToken`、`imagePullSecrets`、`metadata`。

#### Scenario: 最小有效输入

- **WHEN** 调用方只提供可用的 `name`
- **THEN** 输出以 `apiVersion: "v1"`、`kind: "ServiceAccount"` 开头，随后是 `metadata`

#### Scenario: 同时提供全部支持字段

- **WHEN** 调用方同时提供 `automountServiceAccountToken`、`imagePullSecrets` 和 metadata 相关字段
- **THEN** 输出字段顺序为 `apiVersion`、`kind`、`automountServiceAccountToken`、`imagePullSecrets`、`metadata`

### Requirement: metadata 委托与必填 name

系统 MUST 透传调用上下文给 `definitions.objectMeta` 渲染 `metadata`，并 MUST 将渲染结果作为 `metadata` 字段输出。最终 `metadata` MUST 包含 `name`；不包含时 MUST 中断渲染。

#### Scenario: 提供 name

- **WHEN** 调用方提供 `name`
- **THEN** 输出包含该名称的 `metadata.name`，其余 metadata 字段按 `definitions.objectMeta` 契约输出

#### Scenario: 仅提供 generateName

- **WHEN** 调用方只提供 `generateName`，没有 `name` 或 `fullname`
- **THEN** 渲染中断，`metadata` 不输出仅含 `generateName` 的结果

#### Scenario: metadata 渲染结果非法

- **WHEN** `definitions.objectMeta` 返回无法解析为 YAML map 的结果
- **THEN** 渲染中断，失败消息以 `[core.serviceAccount] metadata` 开头

### Requirement: automountServiceAccountToken 渲染

系统 MUST 在 `automountServiceAccountToken` 存在且非空时按 boolean 语义输出；显式 `false` MUST 输出。字段缺失、为空字符串或 `null` 时 MUST NOT 输出该字段。取值无法归一化为 boolean 时 MUST 中断渲染。

#### Scenario: 显式 false

- **WHEN** `automountServiceAccountToken` 为 `false`
- **THEN** 输出 `automountServiceAccountToken: false`

#### Scenario: 缺失

- **WHEN** 调用方未提供 `automountServiceAccountToken`
- **THEN** 输出不包含该字段

#### Scenario: 非法布尔值

- **WHEN** `automountServiceAccountToken` 取值无法归一化为 boolean
- **THEN** 渲染中断，失败消息保留 `[base.bool]` 前缀

### Requirement: imagePullSecrets 归一化与去重

系统 MUST 接受 `LocalObjectReference` array 或 string array，并 MUST 逐元素处理：string 元素 MUST 归一化为仅含 `name` 的引用后交给 `definitions.localObjectReference`；object 元素 MUST 原样交给该能力。每个元素 MUST 委托该能力渲染，回收结果中的空内容 MUST 丢弃，重复结果 MUST 去重；处理后为空时 MUST NOT 输出该字段。

#### Scenario: string array

- **WHEN** `imagePullSecrets` 为 `["secret-1", "secret-2"]`
- **THEN** 输出两项，名称分别为 `secret-1` 和 `secret-2`

#### Scenario: 原生 array

- **WHEN** `imagePullSecrets` 为 `[{name: secret-1}, {name: secret-2}]`
- **THEN** 输出结果与等价 string array 一致

#### Scenario: 混合元素

- **WHEN** `imagePullSecrets` 同时包含 string 和 object 元素
- **THEN** 逐元素按各自类型归一化后输出

#### Scenario: 重复与空结果

- **WHEN** `imagePullSecrets` 含重复引用、或含解析后名称为空的引用
- **THEN** 重复引用只输出一次，名称为空的引用不输出；全部被丢弃时不输出 `imagePullSecrets` 字段

#### Scenario: 非 array 输入

- **WHEN** `imagePullSecrets` 不是 array
- **THEN** 渲染中断，失败消息以 `[core.serviceAccount] imagePullSecrets` 开头

#### Scenario: 非法元素类型

- **WHEN** `imagePullSecrets` 的元素既不是 string 也不是 object
- **THEN** 渲染中断，失败消息以 `[core.serviceAccount] imagePullSecrets` 开头

#### Scenario: 引用名称非法

- **WHEN** 引用名称不符合 `definitions.localObjectReference` 的校验规则
- **THEN** 渲染中断，失败消息保留底层校验能力自身前缀

### Requirement: 已弃用 secrets 忽略

输入中出现的 `secrets` MUST NOT 出现在输出中，且 MUST NOT 触发读取、校验或失败。

#### Scenario: 输入包含 secrets

- **WHEN** 调用方提供 `secrets`
- **THEN** 渲染成功，输出不包含 `secrets` 字段

## 非目标

- 不渲染、不兼容已弃用的 `secrets` 字段。
- 不为 `secrets` 提供输入校验或迁移提示。
