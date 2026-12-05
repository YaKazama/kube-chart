---
change-id: certificates-pod-certificate-request
updated_at: "2026-12-05T11:17:16Z"
---

# certificates.podCertificateRequest

## 目标

- 新增渲染 `certificates.k8s.io/v1beta1` `PodCertificateRequest` 顶层资源的能力，并一并提供 spec 子模板。

## 需求

- `certificates.podCertificateRequest` 是顶层资源入口，输出 `apiVersion`、`kind`、`metadata`、`spec`。
- 顶层字段均必填；`metadata` 与 `spec` 不能为空。
- 按 Kubernetes 官方 API 文档字段顺序渲染。
- 顶层上下文为 `.`；`metadata` 与 `spec` 子模板所需上下文均透传 `.`。
- 新增 `certificates.podCertificateRequestSpec` 子模板，字段顺序为 `maxExpirationSeconds`、`nodeName`、`nodeUID`、`podName`、`podUID`、`serviceAccountName`、`serviceAccountUID`、`signerName`、`stubPKCS10Request`、`unverifiedUserAnnotations`。
- `maxExpirationSeconds` 为 integer，`unverifiedUserAnnotations` 为 object，其余为 string。
- 必填：`nodeName`、`nodeUID`、`podName`、`podUID`、`serviceAccountName`、`serviceAccountUID`、`signerName`、`stubPKCS10Request`；可选：`maxExpirationSeconds`、`unverifiedUserAnnotations`。
- `maxExpirationSeconds` 合法区间为 3600–7862400；超出区间中断渲染。
- 不处理 `pkixPublicKey`、`proofOfPossession`；输入中即使提供也不输出。
- 使用 `certificates.k8s.io/v1beta1`。
- 不渲染 `status`。
- 必填字符串字段要求 string 类型、非空且不能仅为空白；UID 字段不校验 UUID 格式。
- `signerName` 非空时复用 CertificateSigningRequest 的 signerName domain-prefixed path 规则。
- `stubPKCS10Request` 仅校验必填非空 string 并透传，不解析 DER/ASN.1。
- `unverifiedUserAnnotations` 的 key 必须为 domain-prefixed，value 必须为 string，逐项严格校验。
- `maxExpirationSeconds` 缺失时省略，不输出 86400 默认值。

## 期望输入格式

- 父 Chart 传入可写 map；metadata 与 spec 字段平铺，字段命名遵循 Kubernetes 官方 API。

## 约束

- 参考 `apps.deployment` 或其他同类顶层资源模板的顶层结构与失败边界。
- 非法输入必须中断渲染。
- 仅使用 Helm、Sprig 与现有公共模板能力，不新增重复字段逻辑。

## 非目标

- 不渲染 `status`。
- 不处理 `pkixPublicKey`、`proofOfPossession`。
- 不修改现有公共模板或其他资源的可观察行为。
- 不承担父 Chart 的资源编排、Hooks 或多资源组合。

## 验收

- 输出按官方顺序包含非空 `metadata`、`spec`，不包含 `status`、`pkixPublicKey` 与 `proofOfPossession`。
- 缺少任一必填字段、必填字段为空/仅空白或类型非法时渲染失败。
- `signerName` 不符合 domain-prefixed path 规则时渲染失败。
- `stubPKCS10Request` 为非 string、空字符串或仅空白时渲染失败。
- `unverifiedUserAnnotations` 非 object、key 非 domain-prefixed 或 value 非 string 时渲染失败。
- `maxExpirationSeconds` 小于 3600 或大于 7862400 时渲染失败；3600 与 7862400 正常输出。
- `maxExpirationSeconds` 与 `unverifiedUserAnnotations` 缺失时不输出。
- UID 字段为空白字符串或非 string 时渲染失败；不校验 UUID 格式。

## 开放问题

- 无阻塞开放问题。
