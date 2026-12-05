---
change-id: certificates-certificate-signing-request
updated_at: "2026-12-05T09:25:09Z"
---

# certificates.certificateSigningRequest

## 目标

- 新增渲染 `certificates.k8s.io/v1` `CertificateSigningRequest` 顶层资源的能力，并一并提供 spec 子模板。

## 需求

- `certificates.certificateSigningRequest` 是顶层资源入口，输出 `apiVersion`、`kind`、`metadata`、`spec`。
- 顶层字段均必填；`metadata` 与 `spec` 不能为空。
- 按 Kubernetes 官方 API 文档字段顺序渲染。
- 顶层上下文为 `.`；`metadata` 与 `spec` 子模板所需上下文均透传 `.`。
- 新增 `certificates.certificateSigningRequestSpec` 子模板，字段顺序为 `expirationSeconds`、`request`、`signerName`、`usages`。
- `usages` 为 string array，`expirationSeconds` 为 integer，`request`、`signerName` 为 string。
- `request` 与 `signerName` 必填；`expirationSeconds`、`usages` 可选。
- 不实现 `username`、`uid`、`groups`、`extra`；这些字段由 API server 创建时填充且不可变，输入中即使提供也不输出。
- `request` 必填、非空且不能仅为空白；仅作为字符串原样透传，不校验或解析 base64/PEM/ASN.1，结构由 kube-apiserver 校验。
- `usages` 按官方 23 个 KeyUsage 白名单严格校验：`signing`、`digital signature`、`content commitment`、`key encipherment`、`key agreement`、`data encipherment`、`cert sign`、`crl sign`、`encipher only`、`decipher only`、`any`、`server auth`、`client auth`、`code signing`、`email protection`、`s/mime`、`ipsec end system`、`ipsec tunnel`、`ipsec user`、`timestamping`、`ocsp signing`、`microsoft sgc`、`netscape sgc`。
- `signerName` 必填且不可变；以第一个 `/` 分隔 `<domain>/<name>`，`<name>` 可包含后续 `/`；总长度不超过 571 字符；`<domain>` 为 RFC 1123 子域名（1–253 字符）；`<name>` 为 RFC 3986 path 字符（1–317 字符），允许小写字母、数字及 `-`、`_`、`.`、`/` 等。
- `expirationSeconds` 最小值 600；复用现有公共模板，不额外定义上限。
- `signerName` 与 `usages` 元素在解码后去除首尾空白，再执行校验或枚举归一化。
- 不渲染 `status`，与 deployment 等顶层资源模板一致。
- `metadata` 委托 `definitions.objectMeta`，`spec` 委托 `certificates.certificateSigningRequestSpec`。
- `definitions.objectMeta` 在 `CertificateSigningRequest` 身份下 MUST NOT 渲染 `namespace`；该排除由 `definitions.objectMeta` 自身完成，顶层模板不后处理，且不得改变其他资源的 namespace 行为。

## 期望输入格式

- 父 Chart 传入可写 map；metadata 与 spec 字段平铺，字段命名遵循 Kubernetes 官方 API。

## 约束

- 参考 `apps.deployment` 或其他同类顶层资源模板的顶层结构与失败边界。
- 仅使用 Helm、Sprig 与现有公共模板能力，不新增重复字段逻辑；允许为 `definitions.objectMeta` 增加 `CertificateSigningRequest` 的 namespace 排除条件。
- namespace 排除仅限 `CertificateSigningRequest` 身份，其他资源行为不变。

## 非目标

- 不渲染 `status`。
- 不实现 `username`、`uid`、`groups`、`extra`。
- 不改变 `definitions.objectMeta` 对其他资源的 namespace 行为。
- 不修改其他现有公共模板或其他资源的可观察行为。
- 不承担父 Chart 的资源编排、Hooks 或多资源组合。

## 验收

- 输出按官方顺序包含非空 `metadata`、`spec`，不包含 `status`。
- 缺少 `request` 或 `signerName` 时渲染失败；`request` 为空或仅空白时渲染失败。
- `signerName` 不满足 `<domain>/<name>` 结构、长度或字符集规则时渲染失败。
- `usages` 包含 23 个官方值之外的值时渲染失败。
- `expirationSeconds` 小于 600 时渲染失败。
- 输入包含 `username`、`uid`、`groups` 或 `extra` 时，输出不得包含这些字段。
- 输入包含 `namespace` 时，输出 `metadata` 不包含 `namespace`；其他资源的 namespace 行为不变。
- `metadata` 或 `spec` 为空时渲染失败。

## 开放问题

- 无阻塞开放问题。
