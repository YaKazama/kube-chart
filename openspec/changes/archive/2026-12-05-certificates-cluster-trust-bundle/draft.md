---
change-id: certificates-cluster-trust-bundle
updated_at: "2026-12-05T09:49:32Z"
---

# certificates.clusterTrustBundle

## 目标

- 新增渲染 `certificates.k8s.io/v1beta1` `ClusterTrustBundle` 顶层资源的能力，并一并提供 spec 子模板。

## 需求

- `certificates.clusterTrustBundle` 是顶层资源入口，输出 `apiVersion`、`kind`、`metadata`、`spec`。
- 顶层字段均必填；`metadata` 与 `spec` 不能为空。
- 按 Kubernetes 官方 API 文档字段顺序渲染。
- 顶层上下文为 `.`；`metadata` 与 `spec` 子模板所需上下文均透传 `.`。
- 新增 `certificates.clusterTrustBundleSpec` 子模板，字段顺序为 `signerName`、`trustBundle`。
- `trustBundle` 为 string 且必填；非空且不能仅为空白；仅作为字符串原样透传，不解析 PEM/X.509/CA。
- `signerName` 为 string 且可选；非空时按 CertificateSigningRequest 的 signerName domain-prefixed path 规则校验。
- `signerName` 非空时，`metadata.name` 必须以 signerName 的 `/` 转 `:` 形式为前缀；不匹配则拒绝渲染。
- `metadata` 由 `definitions.objectMeta` 渲染；`ClusterTrustBundle` 身份下不渲染 `namespace`，其他资源行为不变。
- `ClusterTrustBundle` 名称使用 `base.name` 的专用 `clustertrustbundle` 模式，允许 `:` 分隔；具体字符集与长度上限按官方名称规则由 `/opsx:spec` 锁定。
- 使用 `certificates.k8s.io/v1beta1`。
- 不渲染 `status`。

## 期望输入格式

- 父 Chart 传入可写 map；metadata 与 spec 字段平铺，字段命名遵循 Kubernetes 官方 API。

## 约束

- 参考 `apps.deployment` 或其他同类顶层资源模板的顶层结构与失败边界。
- 允许为 `definitions.objectMeta` 增加 `ClusterTrustBundle` 的 namespace 排除与专用名称模式选择；允许为 `base.env` 新增名称正则常量、为 `base.name` 新增 `clustertrustbundle` 模式；仅影响该身份。
- 仅使用 Helm、Sprig 与现有公共模板能力，不新增重复字段逻辑。

## 非目标

- 不渲染 `status`。
- 不解析 `trustBundle` 的 PEM/X.509/CA 结构。
- 不改变 `definitions.objectMeta` 对其他资源的 namespace 行为。
- 不改变 `base.name` 其他名称模式的行为。
- 不修改其他现有公共模板或其他资源的可观察行为。
- 不承担父 Chart 的资源编排、Hooks 或多资源组合。

## 验收

- 输出按官方顺序包含非空 `metadata`、`spec`，不包含 `status`。
- 缺少 `trustBundle` 时渲染失败；`trustBundle` 为空或仅空白时渲染失败。
- `signerName` 非空但不符合 domain-prefixed path 规则时渲染失败。
- `signerName` 非空且 `metadata.name` 不以 `/` 转 `:` 形式的前缀开头时渲染失败。
- 输入包含 `namespace` 时，输出 `metadata` 不包含 `namespace`；其他资源的 namespace 行为不变。
- `ClusterTrustBundle` 名称包含 `:` 时按专用模式校验；非法名称渲染失败，其他资源名称行为不变。
- `metadata` 或 `spec` 为空时渲染失败。
- `signerName` 缺失时正常渲染。

## 开放问题

- 无阻塞开放问题。
