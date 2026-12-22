---
updated_at: "2026-12-22T15:51:58Z"
---

# Kubernetes v1.37 API 版本兼容规格

## Purpose

使 `certificates.podCertificateRequest`、`certificates.clusterTrustBundle`、`storagemigration.storageVersionMigration` 三个资源模板依据 Kubernetes 版本输出匹配的 `apiVersion`，并通过公共模板统一版本选择。

## ADDED Requirements

### Requirement: 资源模板按 Kubernetes 版本选择 apiVersion

系统 MUST 在三个资源模板中，按调用方传入的最低 Kubernetes 版本到 API 版本映射，选择不高于当前 Kubernetes 版本的最高匹配 API 版本。当前映射为 Kubernetes v1.37 及以上输出 `v1`，Kubernetes v1.36 及以下输出 `v1beta1`。除 `apiVersion` 选择外，三个模板的字段渲染、字段校验与资源身份行为保持不变。

#### Scenario: Kubernetes v1.37 及以上使用 v1

- **WHEN** 使用 Kubernetes v1.37 及以上版本（以 v1.38 为参考版本）渲染上述三个模板
- **THEN** `certificates.podCertificateRequest` 与 `certificates.clusterTrustBundle` 输出 `apiVersion: "certificates.k8s.io/v1"`，`storagemigration.storageVersionMigration` 输出 `apiVersion: "storagemigration.k8s.io/v1"`

#### Scenario: Kubernetes v1.36 及以下保持 v1beta1

- **WHEN** 使用 Kubernetes v1.36 及以下版本渲染上述三个模板
- **THEN** `certificates.podCertificateRequest` 与 `certificates.clusterTrustBundle` 输出 `apiVersion: "certificates.k8s.io/v1beta1"`，`storagemigration.storageVersionMigration` 输出 `apiVersion: "storagemigration.k8s.io/v1beta1"`

### Requirement: 公共 Kubernetes 版本选择模板

系统 MUST 提供 `base.kubeVersion`、`base.kubeVersionCompare` 与 `base.apiVersion` 公共模板。`base.kubeVersion` 接受 `.Capabilities`，返回去除 `v` 前缀与供应商后缀的 Kubernetes 版本。`base.kubeVersionCompare` 接受 `.Capabilities` 与 semver 约束，返回 `true` 或 `false`。`base.apiVersion` 接受 `.Capabilities` 与最低 Kubernetes 版本到 API 版本段的映射，返回匹配的 API 版本段，供上述三个资源模板拼接 API 组后复用。

版本判定 MUST 使用 `.Capabilities.KubeVersion.Version`。比较前 MUST 去除版本字符串中从第一个 `-` 开始的供应商后缀；去除后缀后的版本 MUST 匹配可选 `v` 前缀的 `MAJOR.MINOR` 或 `MAJOR.MINOR.PATCH`（允许 `+` 构建元数据）。Capabilities 缺失、映射为空、映射阈值非法、API 版本段为空、无匹配版本或版本缺失、不匹配上述格式时 MUST 中断渲染。

#### Scenario: 公共模板选择 v1

- **WHEN** Kubernetes 版本为 v1.37 及以上时，以 `.Capabilities` 与映射 `1.37.0 -> v1`、`0.0 -> v1beta1` 调用 `base.apiVersion`
- **THEN** 公共模板返回 `v1`

#### Scenario: 公共模板选择 v1beta1

- **WHEN** Kubernetes 版本为 v1.36 及以下时，以 `.Capabilities` 与映射 `1.37.0 -> v1`、`0.0 -> v1beta1` 调用 `base.apiVersion`
- **THEN** 公共模板返回 `v1beta1`

#### Scenario: 版本供应商后缀归一化

- **WHEN** `.Capabilities.KubeVersion.Version` 带供应商后缀（如 `v1.37.0-eks-...`）时，以 `.Capabilities` 与映射 `1.37.0 -> v1`、`0.0 -> v1beta1` 调用 `base.apiVersion`
- **THEN** 公共模板去除从第一个 `-` 开始的后缀，按 `1.37.0` 判定版本，返回 `v1`

#### Scenario: Kubernetes 版本缺失或非法

- **WHEN** 未提供有效 Capabilities、映射为空、映射阈值非法、API 版本段为空、无匹配版本，或当前版本缺失、不匹配规定格式时
- **THEN** 渲染中断并报告对应参数、版本、阈值或映射缺失或非法

#### Scenario: 公共 Kubernetes 版本比较

- **WHEN** 以 `.Capabilities` 和 semver 约束 `">= 1.38.0"` 调用 `base.kubeVersionCompare`
- **THEN** 当前版本满足约束时返回字符串 `"true"`，否则返回字符串 `"false"`

## 非目标

- 不改变三个资源模板除 `apiVersion` 选择外的字段渲染、字段校验与资源身份行为。
- 不为其他 Kubernetes API 增加版本兼容选择。
