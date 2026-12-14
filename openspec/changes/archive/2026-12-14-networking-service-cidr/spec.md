---
updated_at: "2026-12-14T09:48:25Z"
---

# networking.serviceCIDR 规格

## Purpose

为 library Chart 提供 `networking.k8s.io/v1` `ServiceCIDR` 资源的顶层渲染能力，并校验其 `spec.cidrs`。

## ADDED Requirements

### Requirement: ServiceCIDR 资源渲染

系统 MUST 按 `apiVersion`、`kind`、`metadata`、`spec` 的官方字段顺序渲染 `networking.k8s.io/v1` `ServiceCIDR`，其中 `apiVersion` 固定为 `networking.k8s.io/v1`，`kind` 固定为 `ServiceCIDR`。

系统 MUST 委托 `definitions.objectMeta` 并透传当前上下文渲染 `metadata`，`metadata` MUST 包含 `name`；系统 MUST 委托 `networking.serviceCIDRSpec` 并透传当前上下文渲染 `spec`，`spec` 不能为空。

系统 MUST 不输出 `status` 与 `metadata.namespace`。

#### Scenario: 最小有效输入

- **WHEN** 提供非空 `name` 与 1 个合法 CIDR
- **THEN** 输出依次包含 `apiVersion: "networking.k8s.io/v1"`、`kind: "ServiceCIDR"`、`metadata.name` 与 `spec.cidrs`，且不包含 `status` 与 `metadata.namespace`

#### Scenario: 缺少名称

- **WHEN** `name` 与 `generateName` 均缺失或为空
- **THEN** 渲染中断

#### Scenario: spec 为空

- **WHEN** `cidrs` 缺失、为空数组，或拆分后不存在有效 CIDR
- **THEN** 渲染中断

### Requirement: cidrs 校验与输出

系统 MUST 要求 `cidrs` 为至少包含 1 个 string 元素的 array；单个元素内 MAY 包含以逗号或空白分隔的多个 CIDR。

系统 MUST 拆分每个元素，去除首尾空白并丢弃空片段。系统 MUST 复用既有 `base.net.cidr` 能力校验每个 CIDR 的合法性与前缀范围（IPv4 前缀 `0-32`、IPv6 前缀 `0-128`、IPv6 禁止 zone 后缀），不满足时中断渲染。

系统 MUST 以 `address/prefix` 形式输出校验通过的 CIDR，保持地址原文并将前缀渲染为十进制整数；系统 MUST 静默去重，并按输入顺序输出。

系统 MUST 在去重后校验数量与地址族：至少 1 个、至多 2 个，且每种 IP 地址族至多 1 个，不满足时中断渲染。

#### Scenario: 单个 IPv4 CIDR

- **WHEN** `cidrs` 为 `["10.0.0.0/8"]`
- **THEN** 输出 `spec.cidrs` 为 `["10.0.0.0/8"]`

#### Scenario: IPv4 与 IPv6 各一个

- **WHEN** `cidrs` 为 `["10.0.0.0/8", "2001:db8::/64"]`
- **THEN** 输出 `spec.cidrs` 为 `["10.0.0.0/8", "2001:db8::/64"]`

#### Scenario: 单项内多个 CIDR

- **WHEN** `cidrs` 为 `["10.0.0.0/8, 2001:db8::/64"]`
- **THEN** 输出 `spec.cidrs` 为 `["10.0.0.0/8", "2001:db8::/64"]`

#### Scenario: 重复 CIDR 静默去重

- **WHEN** `cidrs` 为 `["10.0.0.0/8", "10.0.0.0/08"]`
- **THEN** 输出 `spec.cidrs` 为 `["10.0.0.0/8"]`

#### Scenario: 超过两个 CIDR

- **WHEN** 去重后存在 3 个合法 CIDR
- **THEN** 渲染中断

#### Scenario: 同一地址族多个 CIDR

- **WHEN** 去重后存在 2 个 IPv4 CIDR
- **THEN** 渲染中断

#### Scenario: 非法 CIDR

- **WHEN** 任一片段为裸 IP、缺少 `/`、前缀越界、IPv6 zone 后缀或非 CIDR 文本
- **THEN** 渲染中断

#### Scenario: 元素类型非法

- **WHEN** `cidrs` 不是 array，或任一元素不是 string
- **THEN** 渲染中断

#### Scenario: 拆分后为空

- **WHEN** `cidrs` 元素仅包含分隔符与空白
- **THEN** 渲染中断

## 非目标

- 不渲染 `ServiceCIDR` 的 `status`。
- 不输出 `metadata.namespace`。
- 不处理 `ServiceCIDRList` 或其他 `networking.k8s.io/v1` 资源。
- 不新增 CIDR 校验实现。
