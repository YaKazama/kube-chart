---
updated_at: "2026-12-05T11:20:12Z"
---

# certificates.podCertificateRequest 规格

## Purpose

为 Chart 增加渲染 Kubernetes `certificates.k8s.io/v1beta1` `PodCertificateRequest` 顶层资源及其 spec 字段片段的能力。

## ADDED Requirements

### Requirement: 渲染 certificates.k8s.io/v1beta1 PodCertificateRequest

系统 MUST 通过 `certificates.podCertificateRequest` 渲染单个 `certificates.k8s.io/v1beta1` `PodCertificateRequest`。输出 MUST 依次包含 `apiVersion`、`kind`、`metadata`、`spec`；`apiVersion` MUST 为 `certificates.k8s.io/v1beta1`，`kind` MUST 为 `PodCertificateRequest`。`metadata` 与 `spec` MUST 非空，MUST NOT 输出 `status`。`metadata` 与 `spec` 子模板 MUST 接收当前上下文 `.`。

#### Scenario: 最小有效输入

- **WHEN** 调用方传入 `name`、合法 `namespace` 与全部必填 spec 字段，不提供可选字段
- **THEN** 输出依次包含 `apiVersion`、`kind`、非空 `metadata`（含 `namespace`）、非空 `spec`，不包含 `status`、`pkixPublicKey` 与 `proofOfPossession`

#### Scenario: 输入包含被忽略字段

- **WHEN** 输入还包含 `pkixPublicKey`、`proofOfPossession` 或 `status`
- **THEN** 输出不包含这些字段

#### Scenario: metadata 为空

- **WHEN** 输入无法生成非空 `metadata`（例如 `name` 与 `generateName` 均缺失）
- **THEN** 渲染 MUST 以明确错误中止，不输出资源

#### Scenario: spec 为空

- **WHEN** 任一必填 spec 字段缺失，导致 `spec` 为空
- **THEN** 渲染 MUST 以明确错误中止，不输出资源

### Requirement: 渲染 PodCertificateRequestSpec

系统 MUST 通过 `certificates.podCertificateRequestSpec` 从平铺上下文渲染 `PodCertificateRequestSpec` 字段片段，字段顺序 MUST 为 `maxExpirationSeconds`、`nodeName`、`nodeUID`、`podName`、`podUID`、`serviceAccountName`、`serviceAccountUID`、`signerName`、`stubPKCS10Request`、`unverifiedUserAnnotations`。系统 MUST NOT 输出 `pkixPublicKey`、`proofOfPossession` 或 `status`。

`maxExpirationSeconds` 为可选 integer，合法区间 MUST 为 3600–7862400；缺失或 null 时不输出，超出区间或类型非法时 MUST 以明确错误中止。

`nodeName`、`nodeUID`、`podName`、`podUID`、`serviceAccountName`、`serviceAccountUID`、`signerName`、`stubPKCS10Request` MUST 必填，且 MUST 为 string 类型、非空且不能仅由空白组成；缺失、空字符串、仅空白或非 string 类型时 MUST 以明确错误中止。UID 字段不校验 UUID 格式。

`signerName` 非空时 MUST 复用 CertificateSigningRequest 的 domain-prefixed path 规则：第一个 `/` 之前的 `<domain>` 为 RFC 1123 子域名且长度为 1–253 字符；第一个 `/` 之后的 `<name>` 为 RFC 3986 path 字符且长度为 1–317 字符，可包含后续 `/`；整体长度 MUST NOT 超过 571 字符。

`stubPKCS10Request` MUST 原样输出，MUST NOT 解析 DER 或 ASN.1 结构。

`unverifiedUserAnnotations` 为可选 object；缺失或空对象时不输出。非 object 时 MUST 中断。每个 key MUST 为 domain-prefixed key（恰好一个 `/`，前缀为 RFC 1123 子域名，名称段符合 Kubernetes annotation key 规则），每个 value MUST 为 string；否则 MUST 以明确错误中止。

#### Scenario: 最小 spec

- **WHEN** 输入包含全部必填字段，不提供 `maxExpirationSeconds` 与 `unverifiedUserAnnotations`
- **THEN** 输出按 `nodeName`、`nodeUID`、`podName`、`podUID`、`serviceAccountName`、`serviceAccountUID`、`signerName`、`stubPKCS10Request` 顺序包含字段，不包含可选字段与 `pkixPublicKey`/`proofOfPossession`

#### Scenario: 完整 spec

- **WHEN** 输入还包含 `maxExpirationSeconds: 3600` 与合法 `unverifiedUserAnnotations`
- **THEN** 输出按 API 顺序包含全部字段，annotations key/value 原样输出

#### Scenario: maxExpirationSeconds 边界

- **WHEN** `maxExpirationSeconds` 为 3600 或 7862400
- **THEN** 正常输出；为 3599、7862401 或非 integer 时 MUST 以明确错误中止

#### Scenario: 必填字段缺失或非法

- **WHEN** 任一必填字符串缺失、为空、仅空白或非 string 类型
- **THEN** 渲染 MUST 以明确错误中止

#### Scenario: signerName 非法

- **WHEN** `signerName` 缺少 `/`、结构或长度不符合 CSR domain-prefixed path 规则
- **THEN** 渲染 MUST 以明确错误中止

#### Scenario: stubPKCS10Request 非法

- **WHEN** `stubPKCS10Request` 为空、仅空白或非 string 类型
- **THEN** 渲染 MUST 以明确错误中止

#### Scenario: unverifiedUserAnnotations 非法

- **WHEN** `unverifiedUserAnnotations` 非 object、key 不是 domain-prefixed key 或 value 不是 string
- **THEN** 渲染 MUST 以明确错误中止

## 非目标

- 不输出 `status`。
- 不处理 `pkixPublicKey`、`proofOfPossession`。
- 不解析 `stubPKCS10Request` 的 DER/ASN.1 结构。
- 不校验 UID 的 UUID 格式。
- 不修改现有公共模板或其他资源的可观察行为。
- 不承担父 Chart 的资源编排、Hooks 或多资源组合。
