---
updated_at: "2026-12-19T11:40:31Z"
---

# Gateway API 模板命名规格

## Purpose

统一 Gateway API 扩展模板的分组目录与命名空间，使模板名称从 `gateway-api` 开始并包含分组段，同时记录官方 v1 顶级资源的模板分组规则。

## ADDED Requirements

### Requirement: 分组目录与模板命名

系统 MUST 将路由资源模板归入 `templates/extensions/gateway-api/Routing/`，将共用结构模板保留在 `templates/extensions/gateway-api/Definitions/`；Gateway API 模板名称 MUST 从 `gateway-api` 开始并包含分组段，不再使用 `extensions` 前缀，旧模板名 MUST 不再存在。

#### Scenario: 路由模板归入 Routing 并重命名

- **WHEN** 路由模板 `_TCPRoute.tpl`、`_TCPRouteSpec.tpl`、`_UDPRoute.tpl`、`_UDPRouteSpec.tpl` 归入 `templates/extensions/gateway-api/Routing/`
- **THEN** 模板定义分别命名为 `gateway-api.routing.tcpRoute`、`gateway-api.routing.tcpRouteSpec`、`gateway-api.routing.udpRoute`、`gateway-api.routing.udpRouteSpec`
- **AND** 旧名称 `extensions.gateway-api.tcpRoute`、`extensions.gateway-api.tcpRouteSpec`、`extensions.gateway-api.udpRoute`、`extensions.gateway-api.udpRouteSpec` 不再定义

#### Scenario: Definitions 共用结构重命名

- **WHEN** 共用结构模板 `_BackendRef.tpl`、`_ParentReference.tpl` 保留在 `templates/extensions/gateway-api/Definitions/`
- **THEN** 模板定义分别命名为 `gateway-api.definitions.backendRef`、`gateway-api.definitions.parentReference`
- **AND** 旧名称 `extensions.gateway-api.definitions.backendRef`、`extensions.gateway-api.definitions.parentReference` 不再定义

#### Scenario: 分组目录划分

- **WHEN** 按官方 v1 顶级资源划分 Gateway API 模板
- **THEN** 路由类资源使用 `Routing` 目录，基础设施类资源使用 `Infrastructure` 目录，策略与安全类资源使用 `PolicySecurity` 目录
- **AND** 无单一顶级资源分类的共用结构使用 `Definitions` 目录；允许按分组创建新的分组目录

### Requirement: 模板调用与失败前缀同步

模板内部 `include`、失败信息前缀、整体契约注释示例以及 `examples/TCPRoute.yaml`、`examples/UDPRoute.yaml` 中的调用 MUST 同步为新模板名；渲染出的资源内容 MUST 与重命名前一致，仅模板名与失败前缀变化。

#### Scenario: 示例与内部调用同步

- **WHEN** 使用新模板名渲染 `examples/TCPRoute.yaml` 与 `examples/UDPRoute.yaml` 中的示例
- **THEN** 输出与重命名前一致
- **AND** 模板与示例中不再引用 `extensions.gateway-api.*` 旧名称

#### Scenario: 失败信息前缀同步

- **WHEN** TCPRoute 或 UDPRoute 模板校验失败
- **THEN** 失败信息以新模板名（如 `[gateway-api.routing.tcpRouteSpec]`、`[gateway-api.routing.tcpRoute]`、`[gateway-api.definitions.backendRef]`、`[gateway-api.definitions.parentReference]`）为前缀

### Requirement: Gateway API 分组规则

`openspec/rules/helm-layout.md` MUST 记录 Gateway API 模板命名与分组规则，覆盖命名起点、分组目录、官方 10 个 v1 顶级资源的分组映射与共用结构归属。

#### Scenario: 规则内容完整

- **WHEN** 读取 `openspec/rules/helm-layout.md`
- **THEN** 记录 Gateway API 模板命名从 `gateway-api` 开始、不包含 `extensions` 段且仅适用于 `gateway-api` 项目，模板名称包含分组段
- **AND** 记录官方 10 个 v1 顶级资源分组：`Routing`（`GRPCRoute`、`HTTPRoute`、`TCPRoute`、`TLSRoute`、`UDPRoute`）、`Infrastructure`（`Gateway`、`GatewayClass`、`ListenerSet`）、`PolicySecurity`（`BackendTLSPolicy`、`ReferenceGrant`）
- **AND** 记录无单一顶级资源分类的共用结构划入 `Definitions`，如 `BackendRef`、`ParentReference`

## 非目标

- 不改变 values 输入格式与模板渲染的资源内容、字段顺序、校验与失败边界（模板名与失败前缀除外）。
- 不实现 `GRPCRoute`、`HTTPRoute`、`TLSRoute` 等尚未实现的 Gateway API 资源模板。
- 不调整其他 `extensions/<Project>` 项目的命名规则。
