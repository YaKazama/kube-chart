---
updated_at: "2026-12-07T14:20:31Z"
---

# 核心命名模板 core.persistentVolume 规格

## Purpose

为父 Chart 提供渲染单个 Kubernetes `core/v1 PersistentVolume` 资源的命名模板能力。

## ADDED Requirements

### Requirement: 命名模板标识与调用上下文

系统 MUST 提供命名模板 `core.persistentVolume`，以 `include` 传入的 `.` 作为唯一入参上下文，并返回单个 `core/v1 PersistentVolume` 的 YAML 字符串。

#### Scenario: 以标准调用方式渲染

- **WHEN** 父 Chart 执行 `{{ include "core.persistentVolume" . }}`
- **THEN** 返回结果只包含一个 `PersistentVolume` 资源，不包含资源间文档分隔符

### Requirement: 顶层资源标识与字段顺序

系统 MUST 固定输出 `apiVersion: v1` 与 `kind: PersistentVolume`，并按 `apiVersion`、`kind`、`metadata`、`spec` 的字段顺序渲染，MUST NOT 输出 `status` 字段。

#### Scenario: 顶层标识固定

- **WHEN** 上下文不提供 `apiVersion` 与 `kind`
- **THEN** 输出仍包含 `apiVersion: v1` 与 `kind: PersistentVolume`

#### Scenario: 输入包含 status

- **WHEN** 上下文提供 `status` 字段
- **THEN** 输出不包含 `status`

### Requirement: metadata 渲染

系统 MUST 通过 `definitions.objectMeta` 渲染 `metadata`，输出中 MUST NOT 包含 `namespace`；该共享模板返回空内容时 `metadata` 不输出。

#### Scenario: 输入包含 metadata 字段

- **WHEN** 上下文提供 `name`、`labels` 与 `annotations`
- **THEN** 输出的 `metadata` 包含对应的 `name`、`labels` 与 `annotations`

#### Scenario: 输入包含 namespace

- **WHEN** 上下文提供 `namespace`
- **THEN** 输出的 `metadata` 不包含 `namespace`

### Requirement: spec 委托

系统 MUST 以与 `core.persistentVolume` 相同的 `.` 上下文调用 `core.persistentVolumeSpec`，并把其输出作为 `spec` 字段内容；该子模板返回空内容时 `spec` 不输出。

#### Scenario: 子模板输出作为 spec

- **WHEN** `core.persistentVolumeSpec` 返回有效字段内容
- **THEN** 该内容出现在输出的 `spec` 下

#### Scenario: 子模板接收相同上下文

- **WHEN** 上下文包含 `core.persistentVolumeSpec` 所需的顶层字段
- **THEN** 子模板可直接读取该字段并反映到 `spec` 输出

#### Scenario: 子模板返回非法 YAML

- **WHEN** `core.persistentVolumeSpec` 返回无法解析的内容
- **THEN** 渲染中断，错误信息包含 `[core.persistentVolume] spec`

## 非目标

- 不渲染 `status` 字段。
- 不创建 `core.persistentVolumeSpec` 子模板，也不定义 `PersistentVolumeSpec` 各字段的行为。
- 不负责跨资源编排、Helm Hooks 或 PersistentVolume 与 PersistentVolumeClaim 的绑定。
