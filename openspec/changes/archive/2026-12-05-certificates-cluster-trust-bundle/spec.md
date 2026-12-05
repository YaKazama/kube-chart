---
updated_at: "2026-12-05T10:08:36Z"
---

# certificates.clusterTrustBundle 规格

## Purpose

为 Chart 增加渲染 Kubernetes `certificates.k8s.io/v1beta1` `ClusterTrustBundle` 顶层资源及其 spec 字段片段的能力。

## ADDED Requirements

### Requirement: 渲染 certificates.k8s.io/v1beta1 ClusterTrustBundle

系统 MUST 通过 `certificates.clusterTrustBundle` 渲染单个 `certificates.k8s.io/v1beta1` `ClusterTrustBundle`。输出 MUST 依次包含 `apiVersion`、`kind`、`metadata`、`spec`；`apiVersion` MUST 为 `certificates.k8s.io/v1beta1`，`kind` MUST 为 `ClusterTrustBundle`。`metadata` 与 `spec` MUST 非空，MUST NOT 输出 `status`，且 `metadata` MUST NOT 包含 `namespace`。`metadata` 与 `spec` 子模板 MUST 接收当前上下文 `.`。

当渲染后的 spec 包含非空 `signerName` 时，渲染后的 `metadata.name` MUST 存在，且 MUST 以 `signerName` 将 `/` 替换为 `:` 后的字符串为前缀；缺失或不匹配时 MUST 以明确错误中止。

#### Scenario: 最小有效输入

- **WHEN** 调用方传入 `name` 与非空 `trustBundle`
- **THEN** 输出依次包含 `apiVersion`、`kind`、非空 `metadata`、非空 `spec`，不包含 `status`、`namespace` 与 `signerName`

#### Scenario: signerName 前缀匹配

- **WHEN** `signerName` 为 `example.com/team/signer`，`name` 为 `example.com:team:signer:abc`
- **THEN** 输出包含 `signerName`，且渲染成功

#### Scenario: signerName 非空但 metadata.name 缺失

- **WHEN** `signerName` 非空且 `metadata` 只有 `generateName` 或没有 `name`
- **THEN** 渲染 MUST 以明确错误中止

#### Scenario: signerName 前缀不匹配

- **WHEN** `signerName` 非空且 `metadata.name` 不以 `/` 转 `:` 后的前缀开头
- **THEN** 渲染 MUST 以明确错误中止

#### Scenario: 输入包含 namespace

- **WHEN** 输入包含 `namespace`
- **THEN** 输出中的 `metadata` 不包含 `namespace`

#### Scenario: metadata 为空

- **WHEN** 输入无法生成非空 `metadata`（例如 `name` 与 `generateName` 均缺失）
- **THEN** 渲染 MUST 以明确错误中止，不输出资源

#### Scenario: spec 为空

- **WHEN** `trustBundle` 缺失，导致 `spec` 为空
- **THEN** 渲染 MUST 以明确错误中止，不输出资源

### Requirement: 渲染 ClusterTrustBundleSpec

系统 MUST 通过 `certificates.clusterTrustBundleSpec` 从平铺上下文渲染 `ClusterTrustBundleSpec` 字段片段，字段顺序 MUST 为 `signerName`、`trustBundle`。`trustBundle` MUST 必填；`signerName` 可选。系统 MUST NOT 输出 `status` 或 `spec` 父键。

`trustBundle` MUST 为非空字符串且不能仅由空白组成；渲染 MUST 原样输出该字符串，MUST NOT 解析 PEM、X.509 或 CA 结构。

`signerName` 非空时 MUST 按 YAML 标量解码并去除首尾空白，且 MUST 复用 CertificateSigningRequest 的 domain-prefixed path 规则：第一个 `/` 之前的 `<domain>` 为 RFC 1123 子域名且长度为 1–253 字符；第一个 `/` 之后的 `<name>` 为 RFC 3986 path 字符且长度为 1–317 字符，可包含后续 `/`；整体长度 MUST NOT 超过 571 字符。`signerName` 缺失或为空时 MUST NOT 输出该字段。

#### Scenario: 最小 spec

- **WHEN** 输入包含非空 `trustBundle`
- **THEN** 输出只包含 `trustBundle`，不包含 `signerName`、`status` 或 `spec` 父键

#### Scenario: 带 signerName

- **WHEN** 输入包含 `signerName: example.com/team/signer` 与非空 `trustBundle`
- **THEN** 输出按 `signerName`、`trustBundle` 顺序包含字段

#### Scenario: trustBundle 缺失、为空或仅空白

- **WHEN** `trustBundle` 缺失、为空字符串或仅由空白组成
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

## MODIFIED Requirements

### Requirement: definitions.objectMeta 对 ClusterTrustBundle 的 namespace 与名称校验

系统 MUST 在 `definitions.objectMeta` 的有效资源身份为 `ClusterTrustBundle` 时省略 `namespace` 字段，并使用 ClusterTrustBundle 专用名称模式校验名称：名称 MUST 为冒号分隔的 RFC 1123 子域名序列，长度 MUST NOT 超过 253 字符。其他资源身份的 namespace 与名称行为 MUST 保持不变。

#### Scenario: ClusterTrustBundle 名称

- **WHEN** `_pkind` 为空、`_kind` 为 `ClusterTrustBundle`，`name` 为 `example.com:team:signer:abc`，且输入包含 `namespace`
- **THEN** `definitions.objectMeta` 输出该 `name`，且不输出 `namespace`

#### Scenario: ClusterTrustBundle 名称非法

- **WHEN** `_kind` 为 `ClusterTrustBundle`，`name` 包含空冒号段、下划线或大写字符
- **THEN** `definitions.objectMeta` MUST 以明确错误中止

#### Scenario: 其他资源身份

- **WHEN** `_pkind` 为空、`_kind` 为 `Deployment`，`name` 为 `demo-deploy`，且输入包含合法 `namespace`
- **THEN** `definitions.objectMeta` 按既有行为输出 `name` 与 `namespace`

## 非目标

- 不输出 `status`。
- 不解析 `trustBundle` 的 PEM/X.509/CA 结构。
- 不改变 `definitions.objectMeta` 对其他资源的 namespace 行为。
- 不改变 `base.name` 其他名称模式的行为。
- 不修改其他现有模板的可观察行为。
- 不承担父 Chart 的资源编排、Hooks 或多资源组合。
