# Gateway API Gateway任务

## 实施

- [x] T1 `templates/base/_env.tpl`：在 `GATEWAY.GATEWAY` 常量块新增 `PROTOCOL`、`ADDRESS_TYPE`、`LABEL_VALUE`，表达官方 ProtocolType、AddressType 与 LabelValue 校验模式。
- [x] T2 `templates/extensions/gateway-api/Definitions/_SecretObjectReference.tpl`：新建 `gateway-api.definitions.secretObjectReference`，按 group、kind、name、namespace 顺序渲染并实现必填、可选、格式校验与显式空 group 保留。
- [x] T3 `templates/extensions/gateway-api/Definitions/_ObjectReference.tpl`：新建 `gateway-api.definitions.objectReference`，按 group、kind、name、namespace 顺序渲染并实现必填、可选与格式校验。
- [x] T4 `templates/extensions/gateway-api/Definitions/_LocalParametersReference.tpl`：新建 `gateway-api.definitions.localParametersReference`，按 group、kind、name 顺序渲染并实现必填、格式与显式空 group 保留。
- [x] T5 `templates/extensions/gateway-api/Definitions/_RouteGroupKind.tpl`：新建 `gateway-api.definitions.routeGroupKind`，按 group、kind 顺序渲染并实现可选 group、必填 kind 与格式校验。
- [x] T6 `templates/extensions/gateway-api/Definitions/_LabelSelector.tpl`：新建 `gateway-api.definitions.labelSelector`，按 matchExpressions、matchLabels 顺序渲染原生选择器，校验对象元素、operator/values 适用性并委托 `definitions.labelSelectorRequirement`。
- [x] T7 `templates/extensions/gateway-api/Definitions/_GatewaySpecAddress.tpl`：新建 `gateway-api.definitions.gatewaySpecAddress`，按 type、value、routability 顺序渲染并实现地址类型、长度、routability 自定义前缀与保留域校验。
- [x] T8 `templates/extensions/gateway-api/Definitions/_ListenerTLSConfig.tpl`：新建 `gateway-api.definitions.listenerTLSConfig`，按 mode、certificateRefs、options 顺序渲染，实现 mode 默认 Terminate、Terminate 证书数组条件必填、最多 64 项与 options 上限校验。
- [x] T9 `templates/extensions/gateway-api/Definitions/_RouteNamespaces.tpl`：新建 `gateway-api.definitions.routeNamespaces`，按 from、selector 顺序渲染，实现 from 枚举归一化、Selector 条件必填与 LabelSelector 委托。
- [x] T10 `templates/extensions/gateway-api/Definitions/_AllowedRoutes.tpl`：新建 `gateway-api.definitions.allowedRoutes`，按 namespaces、kinds 顺序渲染，实现 kinds 最多 8 项、顺序保持与 RouteGroupKind 委托。
- [x] T11 `templates/extensions/gateway-api/Definitions/_ListenerNamespaces.tpl`：新建 `gateway-api.definitions.listenerNamespaces`，按 from、selector 顺序渲染，实现 All/Selector/Same/None 枚举归一化、Selector 条件必填与 LabelSelector 委托。
- [x] T12 `templates/extensions/gateway-api/Definitions/_AllowedListeners.tpl`：新建 `gateway-api.definitions.allowedListeners`，渲染可选 namespaces 并委托 `gateway-api.definitions.listenerNamespaces`。
- [x] T13 `templates/extensions/gateway-api/Definitions/_ListenerFilter.tpl`：新建 `gateway-api.definitions.listenerFilter`，按 type、externalAuth、extensionRef 顺序渲染，实现外部认证/扩展引用互斥与 type 对应校验、externalAuth 原生类型守卫及两个结构委托。
- [x] T14 `templates/extensions/gateway-api/Definitions/_ListenerFilters.tpl`：新建 `gateway-api.definitions.listenerFilters`，渲染可选 requests 数组，校验最多 16 项并保持输入顺序。
- [x] T15 `templates/extensions/gateway-api/Definitions/_GatewayBackendTLS.tpl`：新建 `gateway-api.definitions.gatewayBackendTLS`，渲染可选 clientCertificateRef 并委托 `gateway-api.definitions.secretObjectReference`。
- [x] T16 `templates/extensions/gateway-api/Definitions/_FrontendTLSValidation.tpl`：新建 `gateway-api.definitions.frontendTLSValidation`，按 caCertificateRefs、mode 顺序渲染，实现 1～16 项引用数量、mode 枚举归一化与 ObjectReference 委托。
- [x] T17 `templates/extensions/gateway-api/Definitions/_TLSConfig.tpl`：新建 `gateway-api.definitions.tlsConfig`，渲染可选 validation 并委托 `gateway-api.definitions.frontendTLSValidation`。
- [x] T18 `templates/extensions/gateway-api/Definitions/_TLSPortConfig.tpl`：新建 `gateway-api.definitions.tlsPortConfig`，按 port、tls 顺序渲染，实现 required 端口 1～65535 与 required TLSConfig 委托。
- [x] T19 `templates/extensions/gateway-api/Definitions/_FrontendTLSConfig.tpl`：新建 `gateway-api.definitions.frontendTLSConfig`，按 default、perPort 顺序渲染，实现 default 必填、空 TLSConfig 输出 `{}`、perPort 最多 64 项与端口唯一校验。
- [x] T20 `templates/extensions/gateway-api/Definitions/_GatewayTLSConfig.tpl`：新建 `gateway-api.definitions.gatewayTLSConfig`，按 backend、frontend 顺序渲染并委托对应定义。
- [x] T21 `templates/extensions/gateway-api/Definitions/_GatewayInfrastructure.tpl`：新建 `gateway-api.definitions.gatewayInfrastructure`，按 labels、annotations、parametersRef 顺序渲染，实现标签/注解数量与键值格式校验及引用委托。
- [x] T22 `templates/extensions/gateway-api/Definitions/_Listener.tpl`：新建 `gateway-api.definitions.listener`，按 name、hostname、port、protocol、tls、allowedRoutes、filters 顺序渲染，实现名称、主机名、端口、协议归一化与 tls/filters 跨字段约束。
- [x] T23 `templates/extensions/gateway-api/Infrastructure/_GatewaySpec.tpl`：新建 `gateway-api.infrastructure.gatewaySpec`，按官方字段顺序渲染全部 GatewaySpec 字段，实现必填、listeners 1～64 与名称唯一、addresses 最多 16 项及 defaultScope 枚举归一化。
- [x] T24 `templates/extensions/gateway-api/Infrastructure/_Gateway.tpl`：新建 `gateway-api.infrastructure.gateway`，固定 apiVersion/kind，设置 `_kind`/`_rkind` 并移除 `_pkind`，委托 metadata 与 `gateway-api.infrastructure.gatewaySpec`，忽略 status。

## 验证

- [x] V1 `最小 Gateway 场景`：在 `/tmp/sd-kube-chart/gateway-api-gateway/` 的最小 application Chart 中以 `helm template` 渲染仅含 metadata、gatewayClassName 与单个 HTTP Listener 的 Gateway；预期输出含固定 apiVersion/kind、metadata、spec 且无 status，满足 `Gateway 资源输出与元数据` 与 `GatewaySpec 字段顺序与必填约束`。
- [x] V2 `完整原生 Gateway 场景`：使用真实仓库模板渲染覆盖 addresses、infrastructure、allowedListeners、tls（backend/frontend/perPort/validation）、监听器 filters 两种 union 分支、LabelSelector 原生对象与自定义协议/地址类型的完整输入；预期字段顺序、数组顺序与显式空值语义均符合规格，满足 `Listener 字段与跨字段约束`、`ListenerTLSConfig 与 SecretObjectReference`、`AllowedRoutes 与 RouteGroupKind`、`ListenerFilters 与 ListenerFilter 过滤链`、`HTTPExternalAuthFilter 与 LocalObjectReference 原生引用`、`GatewayTLSConfig 与 FrontendTLSConfig`、`FrontendTLSValidation 与 ObjectReference`、`GatewayInfrastructure 基础设施配置`、`AllowedListeners 与 ListenerNamespaces 命名空间选择`、`LabelSelector 原生选择器`、`GatewaySpecAddress 地址项校验`。
- [x] V3 `关键失败场景`：使用真实仓库模板逐项渲染缺失必填、数组超限、重复 Listener 名称、重复 perPort 端口、协议与 tls/filters 冲突、Terminate 缺 certificateRefs、互斥与 type 不对应、字符串简写/空白/null 非对象输入、非法枚举、非法格式、保留 k8s.io 前缀；预期均以对应字段错误中断，满足 `Gateway 原生结构输入边界` 及各 Requirement 失败边界。
- [x] V4 `证据汇总`：在 `/tmp/sd-kube-chart/gateway-api-gateway/evidence/` 生成各场景记录与汇总判定，记录目标模板和真实依赖源码摘要、临时 Chart 副本对应关系、SHA-256、Helm 版本、命令、退出码、关键输出与判定；预期汇总判定全部通过，可直接支持后续摘要级复核。
