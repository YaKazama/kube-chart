---
updated_at: "2026-12-19T09:55:11Z"
---

# 修复 gateway-api.routing.udpRoute 约束问题规格

## ADDED Requirements

### Requirement: UDPRoute 模板命名

系统 MUST 仅以 `extensions.gateway-api.udpRoute`、`extensions.gateway-api.udpRouteSpec`、`extensions.gateway-api.definitions.parentReference` 与 `extensions.gateway-api.definitions.backendRef` 提供 UDPRoute 渲染及引用解析模板；旧 `gateway-api.routing.*` 与 `gateway-api.definitions.*` 名称不再提供。除本规格明确调整的失败边界外，既有输入、输出与失败边界保持不变。

#### Scenario: 通过扩展命名空间调用

- **WHEN** 父 Chart 以 `extensions.gateway-api.udpRoute` 渲染 UDPRoute
- **THEN** 输出包含 `apiVersion`、`kind`、`metadata` 与 `spec` 的 UDPRoute YAML
- **AND** 规格与引用分别委托 `extensions.gateway-api.udpRouteSpec`、`extensions.gateway-api.definitions.parentReference` 与 `extensions.gateway-api.definitions.backendRef` 处理

#### Scenario: 旧命名不再可用

- **WHEN** 父 Chart 以 `gateway-api.routing.udpRoute` 调用模板
- **THEN** 渲染因命名模板不存在而失败

### Requirement: UDPRoute 可选 parentRefs 空值

系统 MUST 将 UDPRoute `spec.parentRefs` 的省略、`null`、空数组与显式空字符串按未设置处理，渲染时不输出 `parentRefs` 字段。

#### Scenario: 显式空字符串

- **WHEN** `spec.parentRefs` 为 `""`
- **THEN** 渲染结果不包含 `parentRefs` 字段

#### Scenario: 空数组与 null

- **WHEN** `spec.parentRefs` 为 `[]` 或 `null`
- **THEN** 渲染结果不包含 `parentRefs` 字段

### Requirement: base.get mergeMode 校验

系统 MUST 在 `base.get` 收到非空且不属于 `left`、`right`、`concat`、`replace` 的 `mergeMode` 时立即中断渲染，并在失败信息中列出合法值；该失败不依赖目标路径是否存在。

#### Scenario: 缺失路径上的非法 mergeMode

- **WHEN** 调用 `base.get` 查询不存在或不含集合值的路径并传入 `mergeMode: "invalid"`
- **THEN** 渲染中断并提示合法 `mergeMode` 集合

## 非目标

- 不调整 `extensions.gateway-api.udpRoute` 调用链及其直接基础依赖之外未被引用的模板。
- 不改变 `spec.rules` 仅接受单条规则、核心组 Service 必填端口及引用简写语法等既有 UDPRoute 语义。
