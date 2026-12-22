# 修复 gateway-api 模板直白写法与渲染问题设计

## 技术目标

- capability：`gateway-api`
- artifact-type：Helm library Chart 命名模板、稳定样例与示例说明
- target：`templates/extensions/gateway-api`

## 设计决策

### Decision: 集中式字段批量处理改为逐字段处理

- requirements：`openspec/rules/helm-templates.md`「直白写法」
- choice：移除 `_HTTPRouteFilter.tpl`、`_GRPCRouteFilter.tpl`、`_HTTPRouteRule.tpl`、`_ListenerFilter.tpl` 的字段定义表与 `range` 循环，以及 `_BackendRef.tpl`、`_ParentReference.tpl` 简写归一化中的键名 `range` 与动态捕获组，按 API 字段顺序逐字段显式取值、校验与委托。
- rationale：字段定义表加 `range` 属于集中式批量处理，违反直白写法并用动态 `include` 隐藏字段来源。

### Decision: 字段渲染就地闭环

- requirements：`openspec/rules/helm-templates.md`「直白写法」
- choice：将所有末尾集中 `base.field` 渲染块移入对应字段的处理块之后，使每个字段按 Kubernetes API 字段顺序就地完成 `取值 → 处理 → 渲染`，不保留集中输出段。
- rationale：字段处理与渲染分离属于集中式批量输出；就地渲染保证源码顺序即输出顺序且行为不变。

### Decision: useDefaultGateways 可选枚举与空字符串处理

- requirements：`Gateway API 路由 useDefaultGateways 校验`
- choice：五个路由 Spec 模板各自内联处理：`base.get` 传 `allowEmpty: false`，缺失或 `null` 按未设置省略，空字符串、仅空白字符串经未命中失败中断，合法值经 `base.string.enum` 归一化后渲染。
- rationale：官方字段为可选枚举 `All`/`None`，`null` 等同未设置，显式空字符串按非法枚举失败。

### Decision: 路由示例与说明对齐扁平输入

- requirements：`Gateway API 路由示例输入与说明一致`
- choice：保持路由模板直接读取 `.` 上的 Spec 字段，将 TCPRoute、UDPRoute、TLSRoute 稳定样例与 `examples/README.md` 的 `spec:` 嵌套结构和字段前缀改为扁平字段，并补充 `useDefaultGateways` 的 `null` 省略与空字符串中断说明。
- rationale：模板已统一为 Spec 字段直读，稳定样例与说明须与实际实现和可渲染示例一致。

### Decision: HTTPRoute 与 GRPCRoute 说明对齐 useDefaultGateways 语义

- requirements：`Gateway API 路由示例输入与说明一致`
- choice：修正 `examples/README.md` 的 HTTPRoute、GRPCRoute 注意事项，写明 `useDefaultGateways` 缺失或 `null` 时省略，空字符串、仅空白字符串或非法枚举中断。
- rationale：说明须与模板可选枚举行为一致，避免将 `null` 描述为中断。

### Decision: 删除 Gateway API LabelSelector 包装模板

- requirements：`Gateway API LabelSelector 复用原生定义`
- choice：删除 `_LabelSelector.tpl` 与 `gateway-api.definitions.labelSelector`，`gateway-api.definitions.routeNamespaces` 与 `gateway-api.definitions.listenerNamespaces` 的 `selector` 直接委托 `definitions.labelSelector`。
- rationale：该模板仅转调原生 LabelSelector，属冗余包装；直接复用可消除重复实现。

### Decision: 去除重复类型门禁与透传别名

- requirements：适用工程规则 `openspec/references/core-capabilities.md`「YAML 解析保护」、`openspec/rules/helm-simplification.md`
- choice：在本次写入边界内删除 `fromYaml` 解析成功后重复的 `kindIs "map"` 检查，`addresses` 直接 `fromYamlArray`，并内联 `_HTTPRouteRule.tpl` 的 `$rule` 透传别名。
- rationale：`fromYaml`/`fromYamlArray` 成功即保证目标类型，重复门禁与透传别名属工程规则禁止的冗余。

### Decision: HTTPRouteTimeouts 时长关系校验

- requirements：`Gateway API v1.7 官方约束补全`
- choice：`gateway-api.definitions.httpRouteTimeouts` 在 `request` 与 `backendRequest` 同时提供时比较时长，`backendRequest` 大于 `request` 时中断。
- rationale：官方要求 `BackendRequest` 不得大于 `Request`，渲染期拒绝越界配置。

### Decision: ClusterTrustBundle 引用禁止 namespace

- requirements：`Gateway API v1.7 官方约束补全`
- choice：`gateway-api.definitions.frontendTLSValidation` 对 `caCertificateRefs` 中 `group` 为 `certificates.k8s.io` 且 `kind` 为 `ClusterTrustBundle` 的引用，设置 `namespace` 时中断。
- rationale：官方实验性约束要求集群级 `ClusterTrustBundle` 引用不得指定 `namespace`。

### Decision: XBackend 引用禁止 port

- requirements：`Gateway API v1.7 官方约束补全`
- choice：在共享 `gateway-api.definitions.backendRef` 中统一拒绝 `group` 为 `gateway.networking.x-k8s.io`、`kind` 为 `XBackend` 且设置 `port` 的引用，覆盖全部 `BackendObjectReference` 消费方。
- rationale：共享渲染器统一校验可避免各消费模板重复实现且保证约束一致。

## 依赖契约

### Dependency: `definitions.labelSelector`

- availability：existing
- source：`templates/api-resources/Definitions/_LabelSelector.tpl`
- operation：consume
- contract：`templates/api-resources/Definitions/_LabelSelector.tpl` 契约注释；本次直接消费其 `matchExpressions` 归一化、`matchLabels` 必填校验与字段渲染，不修改原生实现。

### Dependency: `base.get`

- availability：`existing`
- source：`templates/base/_get.tpl`
- operation：`consume`
- contract：`openspec/references/core-capabilities.md` 的 `base.get` 契约；本次不修改取值与别名规则。
- 本次约束：`useDefaultGateways` 传 `allowEmpty: false`，显式空字符串按未命中记录并在无有效值时中断，`null` 与缺失保持未命中。

### Dependency: `base.field`

- availability：`existing`
- source：`templates/base/_field.tpl`
- operation：`consume`
- contract：`openspec/references/core-capabilities.md` 的 `base.field` 契约。

### Dependency: `base.env`

- availability：`existing`
- source：`templates/base/_env.tpl`
- operation：`consume`
- contract：`templates/base/_env.tpl` 契约注释；本次不新增或修改常量键。

### Dependency: `base.string.normalize`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- contract：`templates/base/_convert.tpl` 中 `base.string.normalize` 契约注释。

### Dependency: `base.string.enum`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- contract：`templates/base/_convert.tpl` 中 `base.string.enum` 契约注释。

### Dependency: `base.isFromYamlError`、`base.isFromYamlArrayError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- contract：`openspec/references/core-capabilities.md#yaml-解析保护`。

### Dependency: `base.scalar.int`、`base.scalar.bool`

- availability：`existing`
- source：`templates/base/_scalar.tpl`
- operation：`consume`
- contract：`openspec/references/core-capabilities.md#yaml-标量归一化`。

### Dependency: `base.map`、`base.slice`、`base.string`、`base.bool`、`base.int`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- contract：`templates/base/_types.tpl` 契约注释。

### Dependency: `base.int.range`、`base.port`

- availability：`existing`
- source：`templates/base/_validate.tpl`
- operation：`consume`
- contract：`templates/base/_validate.tpl` 契约注释。

### Dependency: `base.slice.cleanup`

- availability：`existing`
- source：`templates/base/_collection.tpl`
- operation：`consume`
- contract：`templates/base/_collection.tpl` 契约注释。

### Dependency: `base.namespace`

- availability：`existing`
- source：`templates/base/_k8s.tpl`
- operation：`consume`
- contract：`templates/base/_k8s.tpl` 契约注释。

### Dependency: `base.rawString`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- contract：`templates/base/_convert.tpl` 中 `base.rawString` 契约注释。

## 代码边界

### `templates/extensions/gateway-api/Definitions/_BackendRef.tpl`

- access：write
- operations：`update gateway-api.definitions.backendRef、gateway-api.definitions.backendRef.normalize`
- writable-scopes：`gateway-api.definitions.backendRef、gateway-api.definitions.backendRef.normalize`

### `templates/extensions/gateway-api/Definitions/_AllowedListeners.tpl`

- access：write
- operations：`update gateway-api.definitions.allowedListeners`
- writable-scopes：`gateway-api.definitions.allowedListeners`

### `templates/extensions/gateway-api/Definitions/_GatewayBackendTLS.tpl`

- access：write
- operations：`update gateway-api.definitions.gatewayBackendTLS`
- writable-scopes：`gateway-api.definitions.gatewayBackendTLS`

### `templates/extensions/gateway-api/Definitions/_HTTPRequestMirrorFilter.tpl`

- access：write
- operations：`update gateway-api.definitions.httpRequestMirrorFilter`
- writable-scopes：`gateway-api.definitions.httpRequestMirrorFilter`

### `templates/extensions/gateway-api/Definitions/_TLSConfig.tpl`

- access：write
- operations：`update gateway-api.definitions.tlsConfig`
- writable-scopes：`gateway-api.definitions.tlsConfig`

### `templates/extensions/gateway-api/Definitions/_LabelSelector.tpl`

- access：write
- operations：`remove gateway-api.definitions.labelSelector`
- writable-scopes：整文件（移除）

### `templates/extensions/gateway-api/Definitions/_ParentReference.tpl`

- access：write
- operations：`update gateway-api.definitions.parentReference.normalize`
- writable-scopes：`gateway-api.definitions.parentReference.normalize`

### `templates/extensions/gateway-api/Definitions/_HTTPRouteFilter.tpl`

- access：write
- operations：`update gateway-api.definitions.httpRouteFilter`
- writable-scopes：`gateway-api.definitions.httpRouteFilter`

### `templates/extensions/gateway-api/Definitions/_GRPCRouteFilter.tpl`

- access：write
- operations：`update gateway-api.definitions.grpcRouteFilter`
- writable-scopes：`gateway-api.definitions.grpcRouteFilter`

### `templates/extensions/gateway-api/Definitions/_HTTPRouteRule.tpl`

- access：write
- operations：`update gateway-api.definitions.httpRouteRule`
- writable-scopes：`gateway-api.definitions.httpRouteRule`

### `templates/extensions/gateway-api/Definitions/_ListenerFilter.tpl`

- access：write
- operations：`update gateway-api.definitions.listenerFilter`
- writable-scopes：`gateway-api.definitions.listenerFilter`

### `templates/extensions/gateway-api/Definitions/_AllowedRoutes.tpl`

- access：write
- operations：`update gateway-api.definitions.allowedRoutes`
- writable-scopes：`gateway-api.definitions.allowedRoutes`

### `templates/extensions/gateway-api/Definitions/_FrontendTLSConfig.tpl`

- access：write
- operations：`update gateway-api.definitions.frontendTLSConfig`
- writable-scopes：`gateway-api.definitions.frontendTLSConfig`

### `templates/extensions/gateway-api/Definitions/_FrontendTLSValidation.tpl`

- access：write
- operations：`update gateway-api.definitions.frontendTLSValidation`
- writable-scopes：`gateway-api.definitions.frontendTLSValidation`

### `templates/extensions/gateway-api/Definitions/_GRPCRouteRule.tpl`

- access：write
- operations：`update gateway-api.definitions.grpcRouteRule`
- writable-scopes：`gateway-api.definitions.grpcRouteRule`

### `templates/extensions/gateway-api/Definitions/_GatewayInfrastructure.tpl`

- access：write
- operations：`update gateway-api.definitions.gatewayInfrastructure`
- writable-scopes：`gateway-api.definitions.gatewayInfrastructure`

### `templates/extensions/gateway-api/Definitions/_GatewaySpecAddress.tpl`

- access：write
- operations：`update gateway-api.definitions.gatewaySpecAddress`
- writable-scopes：`gateway-api.definitions.gatewaySpecAddress`

### `templates/extensions/gateway-api/Definitions/_GatewayTLSConfig.tpl`

- access：write
- operations：`update gateway-api.definitions.gatewayTLSConfig`
- writable-scopes：`gateway-api.definitions.gatewayTLSConfig`

### `templates/extensions/gateway-api/Definitions/_HTTPAuthConfig.tpl`

- access：write
- operations：`update gateway-api.definitions.httpAuthConfig`
- writable-scopes：`gateway-api.definitions.httpAuthConfig`

### `templates/extensions/gateway-api/Definitions/_HTTPCORSFilter.tpl`

- access：write
- operations：`update gateway-api.definitions.httpCORSFilter`
- writable-scopes：`gateway-api.definitions.httpCORSFilter`

### `templates/extensions/gateway-api/Definitions/_HTTPExternalAuthFilter.tpl`

- access：write
- operations：`update gateway-api.definitions.httpExternalAuthFilter`
- writable-scopes：`gateway-api.definitions.httpExternalAuthFilter`

### `templates/extensions/gateway-api/Definitions/_HTTPPathMatch.tpl`

- access：write
- operations：`update gateway-api.definitions.httpPathMatch`
- writable-scopes：`gateway-api.definitions.httpPathMatch`

### `templates/extensions/gateway-api/Definitions/_HTTPPathModifier.tpl`

- access：write
- operations：`update gateway-api.definitions.httpPathModifier`
- writable-scopes：`gateway-api.definitions.httpPathModifier`

### `templates/extensions/gateway-api/Definitions/_HTTPRequestRedirectFilter.tpl`

- access：write
- operations：`update gateway-api.definitions.httpRequestRedirectFilter`
- writable-scopes：`gateway-api.definitions.httpRequestRedirectFilter`

### `templates/extensions/gateway-api/Definitions/_HTTPRouteRetry.tpl`

- access：write
- operations：`update gateway-api.definitions.httpRouteRetry`
- writable-scopes：`gateway-api.definitions.httpRouteRetry`

### `templates/extensions/gateway-api/Definitions/_HTTPRouteTimeouts.tpl`

- access：write
- operations：`update gateway-api.definitions.httpRouteTimeouts`
- writable-scopes：`gateway-api.definitions.httpRouteTimeouts`

### `templates/extensions/gateway-api/Definitions/_HTTPURLRewriteFilter.tpl`

- access：write
- operations：`update gateway-api.definitions.httpURLRewriteFilter`
- writable-scopes：`gateway-api.definitions.httpURLRewriteFilter`

### `templates/extensions/gateway-api/Definitions/_Listener.tpl`

- access：write
- operations：`update gateway-api.definitions.listener`
- writable-scopes：`gateway-api.definitions.listener`

### `templates/extensions/gateway-api/Definitions/_ListenerNamespaces.tpl`

- access：write
- operations：`update gateway-api.definitions.listenerNamespaces`
- writable-scopes：`gateway-api.definitions.listenerNamespaces`

### `templates/extensions/gateway-api/Definitions/_ListenerTLSConfig.tpl`

- access：write
- operations：`update gateway-api.definitions.listenerTLSConfig`
- writable-scopes：`gateway-api.definitions.listenerTLSConfig`

### `templates/extensions/gateway-api/Definitions/_RouteNamespaces.tpl`

- access：write
- operations：`update gateway-api.definitions.routeNamespaces`
- writable-scopes：`gateway-api.definitions.routeNamespaces`

### `templates/extensions/gateway-api/Definitions/_SessionPersistence.tpl`

- access：write
- operations：`update gateway-api.definitions.sessionPersistence`
- writable-scopes：`gateway-api.definitions.sessionPersistence`

### `templates/extensions/gateway-api/Definitions/_TLSPortConfig.tpl`

- access：write
- operations：`update gateway-api.definitions.tlsPortConfig`
- writable-scopes：`gateway-api.definitions.tlsPortConfig`

### `templates/extensions/gateway-api/Infrastructure/_GatewaySpec.tpl`

- access：write
- operations：`update gateway-api.infrastructure.gatewaySpec`
- writable-scopes：`gateway-api.infrastructure.gatewaySpec`

### `templates/extensions/gateway-api/Infrastructure/_ListenerSetSpec.tpl`

- access：write
- operations：`update gateway-api.infrastructure.listenerSetSpec`
- writable-scopes：`gateway-api.infrastructure.listenerSetSpec`

### `templates/extensions/gateway-api/Routing/_GRPCRouteSpec.tpl`

- access：write
- operations：`update gateway-api.routing.grpcRouteSpec`
- writable-scopes：`gateway-api.routing.grpcRouteSpec`

### `templates/extensions/gateway-api/Routing/_HTTPRouteSpec.tpl`

- access：write
- operations：`update gateway-api.routing.httpRouteSpec`
- writable-scopes：`gateway-api.routing.httpRouteSpec`

### `templates/extensions/gateway-api/Routing/_TCPRouteSpec.tpl`

- access：write
- operations：`update gateway-api.routing.tcpRouteSpec`
- writable-scopes：`gateway-api.routing.tcpRouteSpec`

### `templates/extensions/gateway-api/Routing/_TLSRouteSpec.tpl`

- access：write
- operations：`update gateway-api.routing.tlsRouteSpec`
- writable-scopes：`gateway-api.routing.tlsRouteSpec`

### `templates/extensions/gateway-api/Routing/_UDPRouteSpec.tpl`

- access：write
- operations：`update gateway-api.routing.udpRouteSpec`
- writable-scopes：`gateway-api.routing.udpRouteSpec`

### `examples/TCPRoute.yaml`

- access：write
- operations：`update values 结构说明与示例区段`
- writable-scopes：`TCPRoute values 结构说明与示例区段`

### `examples/UDPRoute.yaml`

- access：write
- operations：`update values 结构说明与示例区段`
- writable-scopes：`UDPRoute values 结构说明与示例区段`

### `examples/TLSRoute.yaml`

- access：write
- operations：`update values 结构说明与示例区段`
- writable-scopes：`TLSRoute values 结构说明与示例区段`

### `examples/README.md`

- access：write
- operations：`update gateway-api.routing.httpRoute、gateway-api.routing.grpcRoute、gateway-api.routing.tcpRoute、gateway-api.routing.udpRoute、gateway-api.routing.tlsRoute 注意事项`
- writable-scopes：`gateway-api.routing.httpRoute、gateway-api.routing.grpcRoute、gateway-api.routing.tcpRoute、gateway-api.routing.udpRoute、gateway-api.routing.tlsRoute 注意事项区段`

### `templates/base/_get.tpl`

- access：read
- operations：`consume base.get`

### `templates/base/_field.tpl`

- access：read
- operations：`consume base.field`

### `templates/base/_env.tpl`

- access：read
- operations：`consume base.env`

### `templates/base/_convert.tpl`

- access：read
- operations：`consume base.string.normalize、base.string.enum、base.isFromYamlError、base.isFromYamlArrayError、base.rawString`

### `templates/base/_scalar.tpl`

- access：read
- operations：`consume base.scalar.int、base.scalar.bool`

### `templates/base/_types.tpl`

- access：read
- operations：`consume base.map、base.slice、base.string、base.bool、base.int`

### `templates/base/_validate.tpl`

- access：read
- operations：`consume base.int.range、base.port`

### `templates/base/_collection.tpl`

- access：read
- operations：`consume base.slice.cleanup`

### `templates/base/_k8s.tpl`

- access：read
- operations：`consume base.namespace`

## 验证设计

- fixture 边界：在 `/tmp/sd-kube-chart/fix-gateway-api/` 创建最小 `type: application` Chart，真实装载当前 `templates/` 副本；仅入口模板与 values 为 fixture，不替代本次修改的模板实现。
- 最小有效：分别以扁平 Spec 字段的最小输入渲染 HTTPRoute、GRPCRoute、TCPRoute、TLSRoute、UDPRoute；省略 `useDefaultGateways` 时渲染成功且不输出该字段。
- 较完整有效：以 `examples/*.yaml` 末尾的可复制示例渲染 Gateway、GatewayClass、ListenerSet、HTTPRoute、GRPCRoute、TCPRoute、TLSRoute、UDPRoute、BackendTLSPolicy 与 ReferenceGrant；五个路由资源分别传入任意大小写的 `all`、`none` 时输出官方拼写 `All`、`None`。
- 关键失败：五个路由资源经 `.Context` 注入 `useDefaultGateways: ""` 或仅空白字符串时中断，注入 `useDefaultGateways: null` 时省略；非法枚举与非字符串类型中断。
- 直白化回归：验证集中处理重构涉及的互斥、枚举、数组元素与简写归一化仍保持既有成功输出与失败边界，覆盖 HTTPRouteFilter 八字段互斥、GRPCRouteFilter 四字段互斥、ListenerFilter 类型与互斥、HTTPRouteRule 可选结构简写、BackendRef 与 ParentReference 字符串简写、去除重复 YAML 类型门禁后的 map 字段边界（含 `_AllowedListeners.tpl`、`_GatewayBackendTLS.tpl`、`_HTTPRequestMirrorFilter.tpl`、`_TLSConfig.tpl`）及各定义模板字段渲染。
- LabelSelector 复用：`routeNamespaces` 与 `listenerNamespaces` 的非空 `selector` 直接经 `definitions.labelSelector` 渲染，覆盖 `matchExpressions` 原生对象与字符串简写、`matchLabels` 必填非空、缺失 `matchLabels` 中断、空 `selector` 输出 `{}` 与 `from` 为 `Selector` 时缺少 `selector` 中断。
- 官方约束补全：`HTTPRouteTimeouts` 的 `request` 与 `backendRequest` 同时提供时，`backendRequest` 不大于 `request` 成功、大于时中断；`FrontendTLSValidation.caCertificateRefs` 中 `ClusterTrustBundle` 引用未设置 `namespace` 成功、设置时中断；共享 `gateway-api.definitions.backendRef` 覆盖的各 `BackendObjectReference` 消费方中 `XBackend` 未设置 `port` 成功、设置时中断。
- 示例文档：以更新后的 `examples/TCPRoute.yaml`、`examples/UDPRoute.yaml`、`examples/TLSRoute.yaml` 示例 values 渲染成功，输出与扁平输入一致；HTTPRoute、GRPCRoute、TCPRoute、UDPRoute、TLSRoute 的 `examples/README.md` 说明与 `useDefaultGateways` 行为一致。
