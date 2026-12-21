---
change-id: gateway-api-listener-set
updated_at: "2026-12-21T16:05:24Z"
---

# Gateway API ListenerSet 支持

## 目标

- 为 library Chart 提供 Gateway API `ListenerSet` 原生资源模板支持，按官方 API 规范完成所需模板与渲染输出。

## 需求

- 以 https://gateway-api.sigs.k8s.io/reference/api-spec/1.7/spec/#listenerset 为规范来源，按需访问并解析链路上的模板文档路径。
- 涉及的模板一并创建处理。
- 必填、可选、校验、归一化、array 元素数量上限与模板文件目录划分以官方文档分析结果为准。
- 渲染字段顺序遵循官方文档顺序。
- 不处理 status。
- `parentRef` 接受原生对象或抽象正则 `<name>[@namespace][/kind][/group]` 字符串简写。

## 期望输入格式

- 只接受原生格式。
- `parentRef` 额外接受抽象正则 `<name>[@namespace][/kind][/group]`。

## 约束

- 不处理 status。
- 必填、可选、校验、归一化、array 元素数量上限、模板文件目录划分以官方文档分析为准。
- 按官方文档顺序渲染。

## 非目标

- 不实现或渲染 `ListenerSet` 的 `status`。

## 验收

- 提供覆盖 `ListenerSet` 及其关联官方文档要求的模板文件，目录划分符合官方文档分析结论。
- 除 `parentRef` 的抽象简写外仅接受原生格式，渲染字段顺序与官方文档一致，必填、可选、校验、归一化与 array 元素数量上限符合官方规范。
- 渲染输出不包含 `status`。

## 开放问题

- 无
