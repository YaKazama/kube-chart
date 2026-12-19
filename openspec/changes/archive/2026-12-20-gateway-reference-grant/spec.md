---
updated_at: "2026-12-19T16:05:46Z"
---

# Gateway API ReferenceGrant 规格

## Purpose

为 Kubernetes Gateway API v1.7 `gateway.networking.k8s.io/v1` 的 `ReferenceGrant` 提供 Helm library Chart 顶层资源渲染能力，并将 `spec` 委托给固定名称的子模板。

## ADDED Requirements

### Requirement: ReferenceGrant 资源渲染

系统 MUST 提供命名模板 `gateway-api.policySecurity.referenceGrant`，以 `include` 传入的 `.` 作为唯一入参上下文，并将 `.` 向下透传给 `definitions.objectMeta` 与 `gateway-api.policySecurity.referenceGrantSpec`。

#### Scenario: 标准调用渲染

- **WHEN** 父 Chart 以可写 map 上下文执行 `{{ include "gateway-api.policySecurity.referenceGrant" . }}`
- **THEN** 返回结果只包含一个 `ReferenceGrant` 资源，不包含资源间文档分隔符，且两个下游命名模板使用同一 `.` 上下文

### Requirement: 顶层资源标识与字段顺序

系统 MUST 固定输出 `apiVersion: gateway.networking.k8s.io/v1` 与 `kind: ReferenceGrant`，字段顺序 MUST 为 `apiVersion`、`kind`、`metadata`、`spec`，MUST NOT 输出 `status` 字段。系统 MUST 以 `ReferenceGrant` 资源身份委托 `metadata`，MUST 移除输入中的 `_pkind`，内部私有控制键 MUST NOT 进入输出。

#### Scenario: 顶层标识固定

- **WHEN** 上下文不提供 `apiVersion` 与 `kind`，或提供与固定值不同的 `apiVersion` 与 `kind`
- **THEN** 输出仍包含 `apiVersion: "gateway.networking.k8s.io/v1"` 与 `kind: "ReferenceGrant"`

#### Scenario: 输入包含 status 与私有控制键

- **WHEN** 上下文提供 `status`、`_pkind` 或其他内部私有控制键
- **THEN** 输出不包含 `status` 与任何内部私有控制键，委托 `definitions.objectMeta` 时资源身份为 `ReferenceGrant`

#### Scenario: 字段输出顺序

- **WHEN** 渲染成功
- **THEN** 顶层字段依次为 `apiVersion`、`kind`、`metadata`、`spec`

### Requirement: metadata 渲染

系统 MUST 将 `.` 透传给 `definitions.objectMeta`，并将非空 map 结果作为 `metadata` 字段输出；`definitions.objectMeta` 返回非法 YAML 或空内容时 MUST 中断渲染。

#### Scenario: metadata 内容来自 definitions.objectMeta

- **WHEN** 上下文提供 `name`、`namespace`、`labels`、`annotations`
- **THEN** 输出的 `metadata` 包含 `definitions.objectMeta` 按 `ReferenceGrant` 资源身份生成的 `name`、`namespace`、`labels` 与 `annotations`

#### Scenario: metadata 非法或为空

- **WHEN** `definitions.objectMeta` 返回无法解析的 YAML 或空内容
- **THEN** 渲染中断，错误信息包含 `[gateway-api.policySecurity.referenceGrant] metadata`

### Requirement: spec 委托

系统 MUST 以与顶层模板相同的 `.` 上下文调用 `gateway-api.policySecurity.referenceGrantSpec`，并将其非空 map 输出作为 `spec` 字段；该子模板返回空内容或非法 YAML 时 MUST 中断渲染。系统 MUST NOT 在本 change 定义该子模板及 `ReferenceGrantSpec` 的字段行为。

#### Scenario: 子模板输出作为 spec

- **WHEN** `gateway-api.policySecurity.referenceGrantSpec` 返回有效字段 map
- **THEN** 该内容出现在输出的 `spec` 下，且子模板可直接读取顶层上下文字段

#### Scenario: 子模板返回空内容或非法 YAML

- **WHEN** `gateway-api.policySecurity.referenceGrantSpec` 返回空内容
- **THEN** 渲染中断，错误信息包含 `[gateway-api.policySecurity.referenceGrant] spec`
- **WHEN** `gateway-api.policySecurity.referenceGrantSpec` 返回无法解析的 YAML
- **THEN** 渲染中断，错误信息包含 `[gateway-api.policySecurity.referenceGrant] spec`

## 非目标

- 不创建 `gateway-api.policySecurity.referenceGrantSpec`，不定义 `ReferenceGrantSpec` 的字段、类型与校验行为。
- 不实现控制器侧跨命名空间授权逻辑。
