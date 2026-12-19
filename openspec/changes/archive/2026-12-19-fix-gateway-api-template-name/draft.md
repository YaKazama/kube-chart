---
change-id: fix-gateway-api-template-name
updated_at: "2026-12-19T11:39:11Z"
---

# 修正 Gateway API 模板命名

## 目标

- 修正 `templates/extensions/gateway-api` 下的模板命名。

## 需求

- 修正 `templates/extensions/gateway-api` 下的模板命名。
- 模板命名不考虑 `extensions` 段，从 `gateway-api` 开始；该命名约定仅适用于 `gateway-api` 项目。
- 按分组划分模板，允许创建新的分组目录；路由类模板统一归入 `Routing` 目录，模板命名包含分组段，如 `gateway-api.routing.tcpRoute`、`gateway-api.routing.tcpRouteSpec`、`gateway-api.routing.udpRoute`、`gateway-api.routing.udpRouteSpec`。
- `Definitions` 下的 `_BackendRef.tpl`、`_ParentReference.tpl` 也根据官方 10 个顶级模板分类重新设置模板名和划分目录；`BackendRef` 与 `ParentReference` 无单一顶级资源分类，统一划入 `Definitions` 目录，命名为 `gateway-api.definitions.backendRef`、`gateway-api.definitions.parentReference`。
- 官方 10 个 v1 顶级资源的分组映射采用：`Routing`（`GRPCRoute`、`HTTPRoute`、`TCPRoute`、`TLSRoute`、`UDPRoute`）、`Infrastructure`（`Gateway`、`GatewayClass`、`ListenerSet`）、`PolicySecurity`（`BackendTLSPolicy`、`ReferenceGrant`）。
- 对应的 gateway-api 模板命名与分组规则写入 `openspec/rules/helm-layout.md`。

## 期望输入格式

- 无。本次仅调整模板命名与分组组织，不改变 values 输入格式。

## 约束

- 当前 `templates/extensions/gateway-api` 目录下的模板，模板名称允许破坏性修改。
- 模板命名与目录分组遵循 `openspec/rules/helm-layout.md` 的分层与命名约束，并同步更新该文件记录 gateway-api 规则。
- 重命名后同步更新所有 `include` 调用、失败信息前缀、注释示例及 `examples/TCPRoute.yaml`、`examples/UDPRoute.yaml` 中的调用。

## 非目标

- 不改变各模板渲染的资源内容、字段顺序、校验与失败边界。

## 验收

- `templates/extensions/gateway-api` 下模板按分组目录组织，模板命名从 `gateway-api` 开始且与目录分组一致。
- 相关 `include` 调用、失败信息前缀与 `examples/TCPRoute.yaml`、`examples/UDPRoute.yaml` 中的调用同步更新，渲染出的资源内容与改动前一致。
- `openspec/rules/helm-layout.md` 已记录 gateway-api 模板命名与分组规则，包括 `gateway-api` 命名起点、分组目录和官方 10 个顶级资源的分组映射。

## 开放问题

- 无。
