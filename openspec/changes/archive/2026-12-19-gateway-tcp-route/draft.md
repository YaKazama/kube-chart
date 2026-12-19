---
change-id: gateway-tcp-route
updated_at: "2026-12-19T10:54:53Z"
---

# Gateway API TCPRoute

## 目标

- 参照现有 UDPRoute 实现与 Gateway API v1.7 TCPRoute 规格，实现 TCPRoute 资源及链路上涉及的模板。

## 需求

- 实现 Gateway API v1.7 `gateway.networking.k8s.io/v1` 的 `TCPRoute`，行为参照现有 UDPRoute 实现与官方 TCPRoute 文档。
- 实现 TCPRoute 链路上涉及的模板。
- 新增 `extensions.gateway-api.tcpRoute` 与 `extensions.gateway-api.tcpRouteSpec` 模板：固定 `apiVersion: gateway.networking.k8s.io/v1` 和 `kind: TCPRoute`，metadata 委托 `definitions.objectMeta`，spec 覆盖 `parentRefs`、`useDefaultGateways`、`rules`（含 `name` 与 `backendRefs`）并沿用 UDPRoute 的简写与校验行为。
- 在 `templates/base/_env.tpl` 新增 `GATEWAY.TCP_ROUTE.RULE` 规则简写常量。
- 新增与 UDPRoute 对等的 `examples/TCPRoute.yaml` 示例。

## 期望输入格式

- 沿用现有 UDPRoute 输入形式与 Gateway API v1.7 TCPRoute 字段规格，metadata 字段与 `spec` 同层。

## 约束

- 以现有 UDPRoute 实现为行为基线。
- 字段、类型与校验边界以 Gateway API v1.7 TCPRoute 规格为准。
- 新增 `GATEWAY.TCP_ROUTE.RULE` 常量，不改动现有 UDPRoute 模板。

## 非目标

- 不修改现有 UDPRoute 及其他 Gateway API 资源的行为。
- 不实现控制器侧路由逻辑或输出 `status`。

## 验收

- TCPRoute 模板可渲染出符合 Gateway API v1.7 的 `gateway.networking.k8s.io/v1` `TCPRoute` YAML，且 metadata、spec 字段顺序与校验行为与 UDPRoute 基线一致。
- TCPRoute 链路上的常量、Spec 模板与示例文件齐备，非法输入按基线预期失败。
- Helm 渲染验证通过。

## 开放问题

- 无。
