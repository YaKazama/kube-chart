---
change-id: core-namespace
updated_at: "2026-12-06T08:43:46Z"
---

# core.namespace 命名空间模板

## 目标

- 新增 `core.namespace` 模板，按统一名称规则渲染 Namespace 资源。
- 约束 `definitions.objectMeta` 在处理 Namespace 资源时不渲染 `namespace` 字段，且不影响其他资源。

## 需求

- `core.namespace` 使用 `.` 作为上下文，可读取 `name`、`fullname`、`namespace` 三个名称字段。
- 名称解析优先级为 `namespace` > `fullname` > `name`；向 `definitions.objectMeta` 传递前，先将其归一化为 `name`。
- 三个名称字段均为空时中断渲染并报错。
- `core.namespace` 向 `definitions.objectMeta` 传递时不包含 `namespace`，其他字段原样透传。
- `core.namespace` 输出 Namespace 资源，不处理 `spec` 与 `status`。
- 名称按 RFC 1123 校验。采用 RFC 1123 DNS Label：小写字母、数字与中划线，首尾为字母或数字，最多 63 字符；不采用允许点分段的 Subdomain。
- 名称不得为 `default`，也不得匹配 `kube-*`。
- `definitions.objectMeta` 处理 Namespace 资源时忽略 `namespace` 字段且不渲染；其他资源行为保持不变。

## 期望输入格式

- 上下文：`.`。
- 名称字段：`name`、`fullname`、`namespace`，均为可选字符串。

## 非目标

- 不处理 Namespace 的 `spec` 与 `status`。
- 不改变其他使用 `definitions.objectMeta` 的资源行为。

## 验收

- 仅提供 `name`、`fullname` 或 `namespace` 时，`core.namespace` 使用对应值；多值同时存在时按 `namespace` > `fullname` > `name` 取值。
- 三个名称字段均为空时渲染失败。
- 名称为 `default` 或以 `kube-` 开头时渲染失败。
- 名称不符合 RFC 1123 时渲染失败。
- `core.namespace` 输出不包含 `spec` 与 `status`。
- `definitions.objectMeta` 处理 Namespace 资源时不输出 `namespace` 字段；其他资源行为保持不变。
