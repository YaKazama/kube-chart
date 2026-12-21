---
change-id: gateway-api-gateway
updated_at: "2026-12-21T15:02:23Z"
---

# Gateway API Gateway

## 目标

- 为 library Chart 支持 Gateway API v1.7 `gateway` 资源的模板渲染与校验，输入接受原生格式。

## 需求

- 参考 <https://gateway-api.sigs.k8s.io/reference/api-spec/1.7/spec/#gateway>，链路上的模板文档路径根据情况自行访问解析。
- 涉及的模板一并创建处理。
- 不处理 `status`。
- 必填、可选、校验、归一化、array 元素数量上限、模板文件目录划分，以官方文档分析为准。
- 按官方文档顺序渲染。
- 接受原生格式。
- Gateway 资源不做任何字段抽象，只处理原生结构；`protocol` 允许官方定义的自定义域名前缀值。
- `listeners[].filters.requests[]` 下的 `externalAuth`、`extensionRef` 互斥唯一；设置 `type` 时必须有一个对应字段有值。

## 期望输入格式

<!-- 无特殊文本格式，输入为原生 YAML 结构。 -->

## 约束

- 必填、可选、校验、归一化、array 元素数量上限与模板文件目录划分以官方文档分析为准。
- 字段按官方文档顺序渲染。
- 互斥字段与枚举值必须覆盖校验。
- 模板整体放在 `templates/extensions/gateway-api`；具体模板名与存储目录按官方文档分析及 `openspec/rules/helm-layout/extensions/gateway-api.md` 的约定划分（`Gateway` 归属 `Infrastructure`，模板名使用 `gateway-api.infrastructure.<能力>`，共用结构归入 `Definitions` 并使用 `gateway-api.definitions.<能力>`）。

## 非目标

- 不处理 `status`。
- 不提供任何字段的字符串简写或抽象格式。

## 验收

- 模板渲染结果符合 Gateway API v1.7 `Gateway` 官方文档的必填、可选、校验、归一化、array 元素数量上限和字段顺序要求。
- 互斥字段与 `type` 对应关系场景可被验证。
- 涉及的模板已按分析确定的目录划分创建。

## 开放问题

- 无
