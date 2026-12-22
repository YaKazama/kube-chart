---
change-id: fix-gateway-api
updated_at: "2026-12-22T02:18:58Z"
---

# 修复 gateway-api 模板直白写法与渲染问题

## 目标

- 检查并修复 `templates/extensions/gateway-api` 下的模板，使其符合“直白写法”原则。
- 检验相关模板能否通过模板渲染。

## 需求

- 检查 `templates/extensions/gateway-api` 下全部模板是否符合“直白写法”原则。
- 修复两类不符合“直白写法”原则的模板：
  - 字段定义表 + `range` 的集中式批量处理。
  - 先处理全部字段、再在模板末尾集中 `base.field` 渲染的写法，改为逐字段 `取值 → 处理 → 渲染` 闭环。
- 修复 `useDefaultGateways` 的取值处理：HTTPRoute、GRPCRoute、TCPRoute、TLSRoute、UDPRoute 的 Spec 模板按官方可选枚举语义处理，字段缺失或 `null` 时省略，空字符串、仅空白字符串、非法枚举或非字符串类型中断。
- 补齐 Gateway API v1.7 官方约束：`HTTPRouteTimeouts` 中 `request` 与 `backendRequest` 同时提供时 `backendRequest` 不得大于 `request`；`FrontendTLSValidation` 中 `group` 为 `certificates.k8s.io` 且 `kind` 为 `ClusterTrustBundle` 的引用不得设置 `namespace`；`BackendObjectReference` 中 `group` 为 `gateway.networking.x-k8s.io` 且 `kind` 为 `XBackend` 时不得设置 `port`。
- 保持模板的 `spec` 直读形态，修正 `examples/TCPRoute.yaml`、`examples/UDPRoute.yaml`、`examples/TLSRoute.yaml` 与 `examples/README.md` 中残留的 `spec:` 嵌套写法。
- 同步修正 `examples/README.md` 中 HTTPRoute、GRPCRoute 的 `useDefaultGateways` 说明，使其与模板的可选枚举行为一致。
- 删除冗余的 `gateway-api.definitions.labelSelector` 包装模板，`gateway-api.definitions.routeNamespaces` 与 `gateway-api.definitions.listenerNamespaces` 的 `selector` 直接委托 Kubernetes 原生 `definitions.labelSelector`。
- 执行模板渲染验证，确认修正后的示例输入下全部 gateway-api 顶层模板可通过渲染。

## 期望输入格式

## 约束

- “直白写法”按 `openspec/rules/helm-templates.md` 执行：字段处理除必要判断外采用 `取值 → 处理 → 渲染`，非必要禁止集中式批量处理。
- 除 `useDefaultGateways` 行为修复、Gateway API v1.7 官方约束补全与 LabelSelector 复用原生定义外，不改变现有可观察行为与失败边界。

## 非目标

- 不修改 `templates/extensions/gateway-api` 之外的模板。

## 验收

- `templates/extensions/gateway-api` 下的模板不再存在字段定义表 + `range` 的集中式批量处理，以及字段处理与 `base.field` 渲染分离的写法，符合“直白写法”原则。
- `useDefaultGateways` 缺失或 `null` 时省略，经 `.Context` 传入空字符串、仅空白字符串、非法枚举或非字符串类型时按契约中断。
- Gateway API v1.7 官方约束对违规的 `backendRequest`、`ClusterTrustBundle` 引用 `namespace` 与 `XBackend` 引用 `port` 按契约中断。
- `templates/extensions/gateway-api` 不再定义 `gateway-api.definitions.labelSelector`，`routeNamespaces` 与 `listenerNamespaces` 的 `selector` 按原生 `definitions.labelSelector` 契约渲染与失败。
- `examples/TCPRoute.yaml`、`examples/UDPRoute.yaml`、`examples/TLSRoute.yaml` 的示例与 `examples/README.md` 描述与模板的扁平输入及 `useDefaultGateways` 行为一致，且示例可渲染；`examples/README.md` 中 HTTPRoute、GRPCRoute 的 `useDefaultGateways` 说明与模板行为一致。
- 模板渲染验证通过，无渲染错误。

## 开放问题

- 无
