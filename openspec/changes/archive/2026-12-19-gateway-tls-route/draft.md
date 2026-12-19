---
change-id: gateway-tls-route
updated_at: "2026-12-19T14:13:01Z"
---

# Gateway API TLSRoute

## 目标

- 对照 Gateway API v1.7 `gateway.networking.k8s.io/v1` 的 `TLSRoute` 与现有 TCPRoute、UDPRoute 实现，为 TLSRoute 提供与两者同构的 Helm 渲染能力。

## 需求

- 实现 Gateway API v1.7 `gateway.networking.k8s.io/v1` 的 `TLSRoute`，字段、类型与校验边界以官方 TLSRoute 规格及现有 TCPRoute、UDPRoute 基线为准。
- 新增 `gateway-api.routing.tlsRoute` 与 `gateway-api.routing.tlsRouteSpec` 模板：固定 `apiVersion` 与 `kind`，`metadata` 委托 `definitions.objectMeta`，`spec` 覆盖 `parentRefs`、`useDefaultGateways`、`hostnames`、`rules`（含 `name` 与 `backendRefs`）。
- `hostnames` 按官方规格作为必填 SNI 主机名数组处理，支持精确域名与单个通配符首标签，不接受 IP 地址。
- 新增与 TCPRoute、UDPRoute 对等的 `examples/TLSRoute.yaml` 示例。

## 期望输入格式

- 沿用现有 TCPRoute、UDPRoute 的输入形式：`parentRefs` 与 `rules[].backendRefs` 支持对象或字符串简写，`rules` 支持字符串简写或单元素对象数组；`hostnames` 为字符串数组；metadata 字段与 `spec` 同层。

## 约束

- 以现有 TCPRoute、UDPRoute 实现为行为基线。
- 字段、类型与校验边界以 Gateway API v1.7 TLSRoute 规格为准。
- 不修改现有 TCPRoute、UDPRoute 及其他 Gateway API 资源行为。

## 非目标

- 不修改现有 TCPRoute、UDPRoute 及其他 Gateway API 资源的行为。
- 不实现控制器侧路由逻辑或输出 `status`。

## 验收

- `gateway-api.routing.tlsRoute` 可渲染符合 Gateway API v1.7 的 `TLSRoute` YAML，资源顶层字段顺序为 `apiVersion`、`kind`、`metadata`、`spec`，`spec` 与嵌套对象字段顺序与 TCPRoute、UDPRoute 基线一致。
- `parentRefs`、`useDefaultGateways` 与 `rules` 行为与 TCPRoute、UDPRoute 基线一致；`hostnames` 的必填、数量、类型、主机名与通配符校验生效。
- 等价字符串简写与原生数组渲染结果一致，非法输入按预期中断。
- `examples/TLSRoute.yaml` 提供等价的字符串简写与原生数组示例。

## 开放问题

- 无。
