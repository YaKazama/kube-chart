---
change-id: fix-api-group
updated_at: "2026-12-17T07:26:24Z"
---

# 检查并修正 apiGroup / apiGroups 处理

## 目标

- 参照用户给出的各资源字段语义，检查并修正现有 6 个模板中 `apiGroup` / `apiGroups` 字段的类型检查、空字符串与通配符处理，使其与 Kubernetes API 语义一致。

## 需求

- 只处理以下 6 个模板中的 `apiGroup` / `apiGroups` 字段，其他模板和字段不处理：
  - `PolicyRule.apiGroups`（`templates/api-resources/Definitions/_PolicyRule.tpl`，`rbac.authorization.k8s.io/v1`，`[]string`）：允许显式 `""`（核心 API 组）；允许独立 `"*"`（匹配所有 API 组）；`apps*` 等含 `*` 的非独立值以及任何其他含 `*` 的值中断。
  - `Subject.apiGroup`（`templates/api-resources/Old/_Subject.tpl`，`rbac.authorization.k8s.io/v1`，`string`）：`kind: ServiceAccount` 时仅允许省略或显式 `""`（默认 `""`），非空值中断；`kind` 为 `User` 或 `Group` 时必须显式提供且精确等于 `"rbac.authorization.k8s.io"`，缺失、`""`、`"*"` 或其他值中断；所有分支中任何含 `*` 的值均中断。
  - `RoleRef.apiGroup`（`templates/api-resources/Definitions/_RoleRef.tpl`，`rbac.authorization.k8s.io/v1`，`string`）：必须显式提供且精确等于 `"rbac.authorization.k8s.io"`，缺失、`""`、`"*"` 或其他值中断。
  - `TypedLocalObjectReference.apiGroup`（`templates/api-resources/Definitions/_TypedLocalObjectReference.tpl`，`core/v1`，`*string`）：允许缺失或显式 `""`（均按未设置省略输出，不渲染 `apiGroup`）；非空值原样输出；任何含 `*` 的值中断。
  - `TypedObjectReference.apiGroup`（`templates/api-resources/Definitions/_TypedObjectReference.tpl`，`core/v1`，`*string`）：与 `TypedLocalObjectReference` 一致，允许缺失或显式 `""` 并省略输出，禁止含 `*` 的值。
  - `IngressClassParametersReference.apiGroup`（`templates/api-resources/Definitions/_IngressClassParametersReference.tpl`，`networking.k8s.io/v1`，`*string`）：允许缺失或显式 `""`（按未设置省略输出，不渲染 `apiGroup`）；非空值原样输出；任何含 `*` 的值中断。

## 期望输入格式

<!-- 只填写用户明确指定的本次特殊限制。 -->

## 约束

- 检查与修正以用户给出的字段语义和以上确认结果为准。
- 本次只修改上述 6 个模板文件及其契约注释，不修改 examples、README 或其他文件。
- 通配符拒绝范围：仅 `PolicyRule.apiGroups` 允许独立 `"*"`；其他单数 `apiGroup` 字段禁止独立 `"*"`；6 个字段中任何包含 `"*"` 但非独立 `"*"` 的值均中断。
- 指针型 `apiGroup` 的显式 `""` 按未设置处理并省略输出。

## 非目标

- 不扩大至上述 6 个模板之外的其他 `apiGroup` / `apiGroups` 字段或其他文件。
- 不更新 examples、README、openspec 规则与参考文档。

## 验收

- 上述 6 个模板的 `apiGroup` / `apiGroups` 字段在缺失、`""`、`"*"`、含 `*` 的通配符前缀及其他取值下的渲染或中断行为符合对应语义。
- 仅上述 6 个模板文件发生变更。

## 开放问题

- 无。
