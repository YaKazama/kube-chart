---
updated_at: "2026-12-05T09:25:09Z"
---

# certificates.certificateSigningRequest 规格

## Purpose

为 Chart 增加渲染 Kubernetes `certificates.k8s.io/v1` `CertificateSigningRequest` 顶层资源及其 spec 字段片段的能力。

## ADDED Requirements

### Requirement: 渲染 certificates.k8s.io/v1 CertificateSigningRequest

系统 MUST 通过 `certificates.certificateSigningRequest` 渲染单个 `certificates.k8s.io/v1` `CertificateSigningRequest`。输出 MUST 依次包含 `apiVersion`、`kind`、`metadata`、`spec`；`apiVersion` MUST 为 `certificates.k8s.io/v1`，`kind` MUST 为 `CertificateSigningRequest`。`metadata` 与 `spec` MUST 非空，MUST NOT 输出 `status`，且 `metadata` MUST NOT 包含 `namespace`。`metadata` 与 `spec` 子模板 MUST 接收当前上下文 `.`。

#### Scenario: 最小有效输入

- **WHEN** 调用方传入 `name`、非空 `request` 与合法 `signerName`
- **THEN** 输出依次包含 `apiVersion`、`kind`、非空 `metadata`、非空 `spec`，不包含 `status` 与 `metadata.namespace`

#### Scenario: 输入包含 API server 填充字段

- **WHEN** 输入还包含 `username`、`uid`、`groups`、`extra` 或 `status`
- **THEN** 输出不包含这些字段

#### Scenario: 忽略 namespace

- **WHEN** 输入包含 `namespace`
- **THEN** 输出中的 `metadata` 不包含 `namespace`

#### Scenario: metadata 为空

- **WHEN** 输入无法生成非空 `metadata`（例如 `name` 与 `generateName` 均缺失）
- **THEN** 渲染 MUST 以明确错误中止，不输出资源

#### Scenario: spec 为空

- **WHEN** `request` 或 `signerName` 缺失，导致 `spec` 为空
- **THEN** 渲染 MUST 以明确错误中止，不输出资源

### Requirement: 渲染 CertificateSigningRequestSpec

系统 MUST 通过 `certificates.certificateSigningRequestSpec` 从平铺上下文渲染 `CertificateSigningRequestSpec` 字段片段，字段顺序 MUST 为 `expirationSeconds`、`request`、`signerName`、`usages`。`request` 与 `signerName` MUST 必填；`expirationSeconds` 与 `usages` 可选。系统 MUST NOT 输出 `username`、`uid`、`groups`、`extra`。

`request` MUST 为非空字符串且不能仅由空白组成；渲染 MUST 原样输出该字符串，MUST NOT 校验或解析 base64、PEM 或 ASN.1 结构。

`signerName` MUST 按 YAML 标量解码并去除首尾空白后校验，且 MUST 满足 `<domain>/<name>`：第一个 `/` 之前的 `<domain>` MUST 为 RFC 1123 子域名且长度为 1–253 字符；第一个 `/` 之后的 `<name>` MUST 由 RFC 3986 path 字符组成且长度为 1–317 字符，可包含后续 `/`；整体长度 MUST NOT 超过 571 字符。`<domain>` MUST 为小写。

`expirationSeconds` MUST 为 integer，且 MUST 不小于 600。

`usages` MUST 为 string array，空数组 MUST NOT 输出；每个元素 MUST 去除首尾空白并属于官方 23 个 KeyUsage 值：`signing`、`digital signature`、`content commitment`、`key encipherment`、`key agreement`、`data encipherment`、`cert sign`、`crl sign`、`encipher only`、`decipher only`、`any`、`server auth`、`client auth`、`code signing`、`email protection`、`s/mime`、`ipsec end system`、`ipsec tunnel`、`ipsec user`、`timestamping`、`ocsp signing`、`microsoft sgc`、`netscape sgc`。输入 MUST 大小写不敏感归一化为官方拼写。

#### Scenario: 最小 spec

- **WHEN** 输入包含非空 `request` 与合法 `signerName`
- **THEN** 输出按顺序包含 `request`、`signerName`，且不包含 `expirationSeconds`、`usages`、`username`、`uid`、`groups`、`extra`

#### Scenario: 可选字段

- **WHEN** 输入还包含 `expirationSeconds: 3600` 与 `usages: ["client auth", "digital signature"]`
- **THEN** 输出按 `expirationSeconds`、`request`、`signerName`、`usages` 顺序包含全部字段，`usages` 归一化为官方拼写

#### Scenario: request 为空或仅空白

- **WHEN** `request` 缺失、为空字符串或仅由空白组成
- **THEN** 渲染 MUST 以明确错误中止

#### Scenario: signerName 结构非法

- **WHEN** `signerName` 缺少 `/`、`<domain>` 为空、`<name>` 为空或 `<domain>` 包含大写字符
- **THEN** 渲染 MUST 以明确错误中止

#### Scenario: signerName 长度非法

- **WHEN** `signerName` 总长度超过 571、`<domain>` 超过 253 字符或 `<name>` 超过 317 字符
- **THEN** 渲染 MUST 以明确错误中止

#### Scenario: signerName 字符非法

- **WHEN** `signerName` 的 `<name>` 包含 RFC 3986 path 之外的字符
- **THEN** 渲染 MUST 以明确错误中止

#### Scenario: expirationSeconds 小于 600

- **WHEN** `expirationSeconds` 小于 600
- **THEN** 渲染 MUST 以明确错误中止；等于 600 时必须正常输出

#### Scenario: usages 非法

- **WHEN** `usages` 不是 string array、元素不是 string 或元素不在官方 23 个 KeyUsage 值内
- **THEN** 渲染 MUST 以明确错误中止

#### Scenario: API server 填充字段出现在 spec 输入

- **WHEN** 输入包含 `username`、`uid`、`groups` 或 `extra`
- **THEN** 输出不包含这些字段

## MODIFIED Requirements

### Requirement: definitions.objectMeta 对 CertificateSigningRequest 省略 namespace

系统 MUST 在 `definitions.objectMeta` 的有效资源身份为 `CertificateSigningRequest` 时省略 `namespace` 字段；其他资源身份的 namespace 行为 MUST 保持不变。

#### Scenario: CertificateSigningRequest 身份

- **WHEN** `_pkind` 为空、`_kind` 为 `CertificateSigningRequest`，且输入包含 `name` 与 `namespace`
- **THEN** `definitions.objectMeta` 输出不包含 `namespace`

#### Scenario: 其他资源身份

- **WHEN** `_pkind` 为空、`_kind` 为 `Deployment`，且输入包含 `name` 与合法 `namespace`
- **THEN** `definitions.objectMeta` 按既有行为输出 `namespace`

## 非目标

- 不输出 `status`。
- 不实现 `username`、`uid`、`groups`、`extra`。
- 不校验或解析 `request` 的 base64、PEM 或 ASN.1 结构。
- 不改变 `definitions.objectMeta` 对其他资源的 namespace 行为。
- 不修改其他现有模板的可观察行为。
- 不承担父 Chart 的资源编排、Hooks 或多资源组合。
