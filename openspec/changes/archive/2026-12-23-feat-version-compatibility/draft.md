---
change-id: feat-version-compatibility
updated_at: "2026-12-22T15:56:57Z"
---

# Kubernetes v1.37 API 版本兼容

## 目标

- 兼容 Kubernetes v1.37 开始以下 API 进入 v1（GA 状态）：
  - `certificates.podCertificateRequest`
  - `certificates.clusterTrustBundle`
  - `storagemigration.storageVersionMigration`

## 需求

- `certificates.podCertificateRequest`、`certificates.clusterTrustBundle`、`storagemigration.storageVersionMigration` 是模板名称。
- 按 `.Capabilities.KubeVersion` 动态选择 apiVersion。
- 在 Kubernetes v1.37 及以上，上述三个模板的 apiVersion 使用 `v1`，以 Kubernetes v1.38 为准。
- 在 Kubernetes v1.36 及以下，上述三个模板继续使用当前的 `v1beta1`。
- 公共模板动态归一化 `.Capabilities.KubeVersion.Version`，并按调用方传入的最低 Kubernetes 版本到 API 版本映射选择 apiVersion。
- 公共模板 `base.kubeVersionCompare` 接受 `.Capabilities` 与 semver 约束，返回 `true` 或 `false` 字符串。

## 期望输入格式

## 约束

## 非目标

## 验收

- 在 Kubernetes v1.37 及以上渲染时，`certificates.podCertificateRequest`、`certificates.clusterTrustBundle`、`storagemigration.storageVersionMigration` 对应的 apiVersion 为 `v1`。
- 在 Kubernetes v1.36 及以下渲染时，上述三个模板的 apiVersion 保持 `v1beta1`。
- 公共模板按 `.Capabilities.KubeVersion` 动态选择 apiVersion。
- 公共模板 `base.kubeVersionCompare` 按 `.Capabilities.KubeVersion` 与 semver 约束返回 `true` 或 `false` 字符串。

## 开放问题

- 无
