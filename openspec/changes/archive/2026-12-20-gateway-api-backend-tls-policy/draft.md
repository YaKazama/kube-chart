---
change-id: gateway-api-backend-tls-policy
updated_at: "2026-12-20T07:46:21Z"
---

# Gateway API BackendTLSPolicy 模板

## 目标

- 为 `gateway.networking.k8s.io/v1` 的 `BackendTLSPolicy` 提供 Helm library Chart 模板渲染能力。
- `BackendTLSPolicy` 涉及的模板若不存在，本次一并创建。

## 需求

- 覆盖 `BackendTLSPolicy` 顶层资源与其 `spec` 涉及的全部模板，模板若不存在则一并创建。
- `targetRefs` 元素接受原生对象或抽象字符串；抽象字符串格式为 `<name>[#sectionName]/<kind>/<group>`。
- `targetRefs` 同一数组允许原生对象与抽象字符串混写。
- 同一 `targetRefs` target（`group`、`kind`、`name` 相同）混用整资源与 `sectionName` 选择时中断报错。
- `validation` 接受原生对象或抽象字符串；两种抽象字符串均可用。
- `validation` 抽象字符串中的引用列表项使用 `<group>/<kind>/<name>`。
- `wellKnownCACertificates` 在抽象字符串中只接受枚举值 `System`。
- `wellKnownCACertificates` 与 `caCertificateRefs` 互斥必填，两者均未提供或同时提供时中断报错：`@wellKnownCACertificates` 映射到 `wellKnownCACertificates`，`@(...)` 映射到 `caCertificateRefs`。
- `subject` 为固定界定词，前后用任意空格分隔；`subject (...)` 映射到 `subjectAltNames`。
- `subjectAltNames` 下 `SubjectAltName` 的 `hostname` 与 `uri` 根据 `type` 取值互斥必填：`Hostname` 对应 `hostname`，`URI` 对应 `uri`。
- 原生格式与抽象格式均可接受。
- 数组字段均处理去空、去重与元素数量上限：optional 字段为空时不渲染，超过元素上限时中断报错；required 字段在设置时，元素数量不在合法范围内时中断报错。
- `spec` 下的字段提级到与 `metadata` 同层输入，values 中不出现 `spec` 外层键，与 `apps.deployment` 模板一致。
- 参考 Gateway API v1.7 规范：
  - <https://gateway-api.sigs.k8s.io/reference/api-spec/1.7/spec/#backendtlspolicy>
  - <https://gateway-api.sigs.k8s.io/reference/api-spec/1.7/spec/#backendtlspolicyspec>
  - <https://gateway-api.sigs.k8s.io/reference/api-spec/1.7/spec/#localpolicytargetreferencewithsectionname>
  - <https://gateway-api.sigs.k8s.io/reference/api-spec/1.7/spec/#backendtlspolicyvalidation>
  - <https://gateway-api.sigs.k8s.io/reference/api-spec/1.7/spec/#localobjectreference>
  - <https://gateway-api.sigs.k8s.io/reference/api-spec/1.7/spec/#subjectaltname>

## 期望输入格式

<!-- 只填写用户明确指定的本次特殊限制。 -->

- `targetRefs` 元素抽象字符串：`<name>[#sectionName]/<kind>/<group>`；`kind` 必填；`group` 必填，为空字符串（核心 API 组）时使用尾随空段，如 `backend/Service/`。
- `validation` 抽象字符串：
  - `<hostname>[@wellKnownCACertificates][ subject (<type>:<hostname|uri>, ...)]`
  - `<hostname>@(<group>/<kind>/<name>, ...)[ subject (<type>:<hostname|uri>, ...)]`
- `wellKnownCACertificates` 占位只接受枚举值 `System`。
- `subject` 为固定界定词，前后用任意空格分隔；括号内为逗号分隔的 `<type>:<hostname|uri>` 列表。

## 约束

- 模板归属按上一轮分析确定：
  - `PolicySecurity`：`gateway-api.policySecurity.backendTLSPolicy`、`gateway-api.policySecurity.backendTLSPolicySpec`。
  - `Definitions`：`gateway-api.definitions.localPolicyTargetReferenceWithSectionName`、`gateway-api.definitions.backendTLSPolicyValidation`、`gateway-api.definitions.localObjectReference`、`gateway-api.definitions.subjectAltName`。
  - 各抽象字符串对应的归一化定义随相关模板一并创建。
- 复用既有 `definitions.objectMeta` 与 `base` 能力，不重复实现。

## 非目标

- 不修改既有 Gateway API 模板的行为。
- 不渲染 `BackendTLSPolicy.status`。

## 验收

- `BackendTLSPolicy` 资源入口、Spec 与全部缺失的关联模板均已创建并可渲染。
- `targetRefs` 原生对象与 `<name>[#sectionName]/<kind>/<group>` 抽象字符串混写时渲染结果一致，并满足去空、去重与 API 数量范围校验。
- 同一 `targetRefs` target 混用整资源与 `sectionName` 选择时中断报错。
- `validation` 原生对象与两种抽象字符串渲染结果一致；`wellKnownCACertificates` 只接受 `System`，与 `caCertificateRefs` 互斥必填，`subject` 映射到 `subjectAltNames`。
- `SubjectAltName` 的 `hostname` 与 `uri` 按 `type` 互斥必填。
- optional 数组为空时不渲染、超过元素上限时中断报错；required 数组设置时，元素数量不在合法范围内时中断报错。
- `spec` 字段提级输入，values 中无需 `spec` 外层键，渲染输出包含 `spec`。

## 开放问题

- 无。
