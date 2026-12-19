# Gateway API 项目

- 模板名包含分组段，使用 `gateway-api.<分组>.<能力>`，例如 `gateway-api.routing.tcpRoute`、`gateway-api.definitions.backendRef`。
- `extensions/gateway-api` 模板按官方 v1 顶级资源分组目录组织：`Routing`（`GRPCRoute`、`HTTPRoute`、`TCPRoute`、`TLSRoute`、`UDPRoute`）、`Infrastructure`（`Gateway`、`GatewayClass`、`ListenerSet`）、`PolicySecurity`（`BackendTLSPolicy`、`ReferenceGrant`）；允许创建新的分组目录。
- 无单一顶级资源分类的共用结构归入 `Definitions`，如 `BackendRef`、`ParentReference`。
