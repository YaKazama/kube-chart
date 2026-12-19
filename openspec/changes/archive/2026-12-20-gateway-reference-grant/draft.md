---
change-id: gateway-reference-grant
updated_at: "2026-12-19T16:03:33Z"
---

# Gateway API ReferenceGrant 模板

## 目标

- 新增 `gateway-api.policySecurity.referenceGrant` 顶层模板，按 Gateway API v1.7 ReferenceGrant 规范输出资源清单。

## 需求

- 顶层模板名称为 `gateway-api.policySecurity.referenceGrant`。
- 模板向下透传上下文 `.`。
- 参考 Gateway API v1.7 ReferenceGrant 规范：<https://gateway-api.sigs.k8s.io/reference/api-spec/1.7/spec/#referencegrant>
- `apiVersion` 与 `kind` 使用固定值。
- `metadata` 复用 `definitions.objectMeta`，并透传 `.`。
- `spec` 以 `include` 引用子模板名称 `gateway-api.policySecurity.referenceGrantSpec`，本 change 只用名称占位，不创建该子模板。
- `spec` 不能为空。

## 非目标

- 不创建 `gateway-api.policySecurity.referenceGrantSpec` 子模板。
- `[AI 推断]` 不调整其他 Gateway API 资源模板。

## 验收

- 顶层模板渲染结果包含固定 `apiVersion` / `kind`、由 `definitions.objectMeta` 生成的 `metadata`，以及非空 `spec`。
- `gateway-api.policySecurity.referenceGrantSpec` 未创建，顶层模板以该名称占位引用。
- `gateway-api.policySecurity.referenceGrantSpec` 返回空内容时渲染中断。

## 开放问题

- 无。
