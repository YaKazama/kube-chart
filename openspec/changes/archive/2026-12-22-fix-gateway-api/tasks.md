# 修复 gateway-api 模板直白写法与渲染问题任务

## 实施

- [x] T1 `templates/extensions/gateway-api/Definitions/_BackendRef.tpl`：移除 `gateway-api.definitions.backendRef.normalize` 的键名 `range` 与动态捕获组，逐字段显式提取 name、namespace、port、weight、kind、group；在 `gateway-api.definitions.backendRef` 中拒绝 `group` 为 `gateway.networking.x-k8s.io`、`kind` 为 `XBackend` 且设置 `port` 的引用，覆盖全部消费方。
- [x] T2 `templates/extensions/gateway-api/Definitions/_ParentReference.tpl`：移除 `gateway-api.definitions.parentReference.normalize` 的键名 `range` 与动态捕获组，逐字段显式提取 name、namespace、port、sectionName、kind、group，保持字段与失败边界不变。
- [x] T3 `templates/extensions/gateway-api/Definitions/_HTTPRouteFilter.tpl`：移除 `$fieldDefines` 列表与 `range`，按 API 字段顺序逐字段处理八个配置字段及互斥、type 对应关系，并通过 `base.field` 就地渲染。同时移除 `fromYaml` 解析成功后重复的 `kindIs "map"` 检查。
- [x] T4 `templates/extensions/gateway-api/Definitions/_GRPCRouteFilter.tpl`：移除 `$fieldDefines` 列表与 `range`，按 API 字段顺序逐字段处理四个配置字段及互斥、type 对应关系，并通过 `base.field` 就地渲染。同时移除 `fromYaml` 解析成功后重复的 `kindIs "map"` 检查。
- [x] T5 `templates/extensions/gateway-api/Definitions/_HTTPRouteRule.tpl`：移除 `$optionalDefines` 列表、`range` 与末尾集中渲染，按 API 字段顺序逐字段完成 name、matches、filters、backendRefs、timeouts、retry、sessionPersistence 的取值、处理与渲染。同时内联 `$rule` 透传别名并直接使用 `.`。
- [x] T6 `templates/extensions/gateway-api/Definitions/_ListenerFilter.tpl`：移除配置字段与别名的集中 `range` 类型检查与末尾集中渲染，按 API 字段顺序逐字段处理 externalAuth、extensionRef 校验并就地渲染。同时移除 `fromYaml` 解析成功后重复的 `kindIs "map"` 检查。
- [x] T7 `templates/extensions/gateway-api/Definitions/_Listener.tpl`：将末尾集中渲染改为 name、hostname、port、protocol、tls、allowedRoutes、filters 逐字段处理后就地 `base.field` 渲染，保持字段顺序与既有校验。同时移除 `fromYaml` 解析成功后重复的 `kindIs "map"` 检查。
- [x] T8 `templates/extensions/gateway-api/Definitions/_ListenerTLSConfig.tpl`：将末尾集中渲染改为 mode、certificateRefs、options 逐字段处理后就地 `base.field` 渲染，保持条件必填与输出顺序。同时移除 `fromYaml` 解析成功后重复的 `kindIs "map"` 检查。
- [x] T9 `templates/extensions/gateway-api/Definitions/_ListenerNamespaces.tpl`：将末尾集中渲染改为 from、selector 逐字段处理后就地 `base.field` 渲染，selector 非空时直接委托 `definitions.labelSelector`，保持输出顺序。同时移除 `fromYaml` 解析成功后重复的 `kindIs "map"` 检查。
- [x] T10 `templates/extensions/gateway-api/Definitions/_RouteNamespaces.tpl`：将末尾集中渲染改为 from、selector 逐字段处理后就地 `base.field` 渲染，selector 非空时直接委托 `definitions.labelSelector`，保持输出顺序。同时移除 `fromYaml` 解析成功后重复的 `kindIs "map"` 检查。
- [x] T11 `templates/extensions/gateway-api/Definitions/_TLSPortConfig.tpl`：将末尾集中渲染改为 port、tls 逐字段处理后就地 `base.field` 渲染，保持输出顺序与失败边界。同时移除 `fromYaml` 解析成功后重复的 `kindIs "map"` 检查。
- [x] T12 `templates/extensions/gateway-api/Definitions/_GatewayTLSConfig.tpl`：将末尾集中渲染改为 backend、frontend 逐字段处理后就地 `base.field` 渲染，保持输出顺序与失败边界。同时移除 `fromYaml` 解析成功后重复的 `kindIs "map"` 检查。
- [x] T13 `templates/extensions/gateway-api/Definitions/_GatewayInfrastructure.tpl`：将末尾集中渲染改为 labels、annotations、parametersRef 逐字段处理后就地 `base.field` 渲染，保持输出顺序与失败边界。同时移除 `fromYaml` 解析成功后重复的 `kindIs "map"` 检查。
- [x] T14 `templates/extensions/gateway-api/Definitions/_GatewaySpecAddress.tpl`：将末尾集中渲染改为 type、value、routability 逐字段处理后就地 `base.field` 渲染，保持输出顺序与失败边界。
- [x] T15 `templates/extensions/gateway-api/Definitions/_AllowedRoutes.tpl`：将末尾集中渲染改为 namespaces、kinds 逐字段处理后就地 `base.field` 渲染，保持输出顺序与失败边界。同时移除 `fromYaml` 解析成功后重复的 `kindIs "map"` 检查。
- [x] T16 `templates/extensions/gateway-api/Definitions/_FrontendTLSConfig.tpl`：将末尾集中渲染改为 default、perPort 逐字段处理后就地 `base.field` 渲染，保持输出顺序与失败边界。同时移除 `fromYaml` 解析成功后重复的 `kindIs "map"` 检查。
- [x] T17 `templates/extensions/gateway-api/Definitions/_FrontendTLSValidation.tpl`：将末尾集中渲染改为 caCertificateRefs、mode 逐字段处理后就地 `base.field` 渲染，并拒绝 group 为 `certificates.k8s.io`、kind 为 `ClusterTrustBundle` 的引用设置 `namespace`，保持输出顺序与其余失败边界。
- [x] T18 `templates/extensions/gateway-api/Definitions/_HTTPAuthConfig.tpl`：将末尾集中渲染改为 path、allowedHeaders、allowedResponseHeaders 逐字段处理后就地 `base.field` 渲染，保持输出顺序与失败边界。
- [x] T19 `templates/extensions/gateway-api/Definitions/_HTTPCORSFilter.tpl`：将末尾集中渲染改为 allowOrigins、allowCredentials、allowMethods、allowHeaders、exposeHeaders、maxAge 逐字段处理后就地 `base.field` 渲染，保持输出顺序与失败边界。
- [x] T20 `templates/extensions/gateway-api/Definitions/_HTTPExternalAuthFilter.tpl`：将末尾集中渲染改为 protocol、backendRef、grpc、http、forwardBody 逐字段处理后就地 `base.field` 渲染，保持互斥校验与输出顺序。同时移除 `fromYaml` 解析成功后重复的 `kindIs "map"` 检查。
- [x] T21 `templates/extensions/gateway-api/Definitions/_HTTPPathMatch.tpl`：将末尾集中渲染改为 type、value 逐字段处理后就地 `base.field` 渲染，保持输出顺序与失败边界。
- [x] T22 `templates/extensions/gateway-api/Definitions/_HTTPPathModifier.tpl`：将末尾集中渲染改为 type、replaceFullPath、replacePrefixMatch 逐字段处理后就地 `base.field` 渲染，保持输出顺序与失败边界。
- [x] T23 `templates/extensions/gateway-api/Definitions/_HTTPRequestRedirectFilter.tpl`：将末尾集中渲染改为 scheme、hostname、path、port、statusCode 逐字段处理后就地 `base.field` 渲染，保持输出顺序与失败边界。同时移除 `fromYaml` 解析成功后重复的 `kindIs "map"` 检查。
- [x] T24 `templates/extensions/gateway-api/Definitions/_HTTPRouteRetry.tpl`：将末尾集中渲染改为 codes、attempts、backoff 逐字段处理后就地 `base.field` 渲染，保持输出顺序与失败边界。
- [x] T25 `templates/extensions/gateway-api/Definitions/_HTTPRouteTimeouts.tpl`：将末尾集中渲染改为 request、backendRequest 逐字段处理后就地 `base.field` 渲染，并在两者同时提供时拒绝大于 request 的 backendRequest，保持输出顺序与其余失败边界。
- [x] T26 `templates/extensions/gateway-api/Definitions/_HTTPURLRewriteFilter.tpl`：将末尾集中渲染改为 hostname、path 逐字段处理后就地 `base.field` 渲染，保持输出顺序与失败边界。同时移除 `fromYaml` 解析成功后重复的 `kindIs "map"` 检查。
- [x] T27 `templates/extensions/gateway-api/Definitions/_GRPCRouteRule.tpl`：将末尾集中渲染改为 name、matches、filters、backendRefs、sessionPersistence 逐字段处理后就地 `base.field` 渲染，保持输出顺序与失败边界。
- [x] T28 `templates/extensions/gateway-api/Definitions/_SessionPersistence.tpl`：将末尾集中渲染改为 absoluteTimeout、type、cookie、header 逐字段处理后就地 `base.field` 渲染，保持互斥、条件必填与输出顺序。同时移除 `fromYaml` 解析成功后重复的 `kindIs "map"` 检查。
- [x] T29 `templates/extensions/gateway-api/Infrastructure/_GatewaySpec.tpl`：将末尾集中渲染改为 gatewayClassName、listeners、addresses、infrastructure、allowedListeners、tls、defaultScope 逐字段处理后就地 `base.field` 渲染，保持输出顺序与失败边界。同时移除 `fromYaml` 解析成功后重复的 `kindIs "map"` 检查，`addresses` 直接以 `fromYamlArray` 解析。
- [x] T30 `templates/extensions/gateway-api/Infrastructure/_ListenerSetSpec.tpl`：将末尾集中渲染改为 parentRef、listeners 逐字段处理后就地 `base.field` 渲染，保持输出顺序与失败边界。
- [x] T31 `templates/extensions/gateway-api/Routing/_HTTPRouteSpec.tpl`：将 `useDefaultGateways` 改为 `base.get`（`allowEmpty: false`）与 `base.string.enum` 处理，缺失或 `null` 时省略，空字符串、仅空白字符串、非法枚举或非字符串类型中断，并移除手工数据源存在性扫描，保持其余字段与输出顺序不变。
- [x] T32 `templates/extensions/gateway-api/Routing/_GRPCRouteSpec.tpl`：将 `useDefaultGateways` 改为 `base.get`（`allowEmpty: false`）与 `base.string.enum` 处理，缺失或 `null` 时省略，空字符串、仅空白字符串、非法枚举或非字符串类型中断，并移除手工数据源存在性扫描，保持其余字段与输出顺序不变。
- [x] T33 `templates/extensions/gateway-api/Routing/_TCPRouteSpec.tpl`：将 `useDefaultGateways` 改为 `base.get`（`allowEmpty: false`）与 `base.string.enum` 处理，缺失或 `null` 时省略，空字符串、仅空白字符串、非法枚举或非字符串类型中断，并移除手工数据源存在性扫描，保持其余字段与输出顺序不变。
- [x] T34 `templates/extensions/gateway-api/Routing/_TLSRouteSpec.tpl`：将 `useDefaultGateways` 改为 `base.get`（`allowEmpty: false`）与 `base.string.enum` 处理，缺失或 `null` 时省略，空字符串、仅空白字符串、非法枚举或非字符串类型中断，并移除手工数据源存在性扫描，保持其余字段与输出顺序不变。
- [x] T35 `templates/extensions/gateway-api/Routing/_UDPRouteSpec.tpl`：将 `useDefaultGateways` 改为 `base.get`（`allowEmpty: false`）与 `base.string.enum` 处理，缺失或 `null` 时省略，空字符串、仅空白字符串、非法枚举或非字符串类型中断，并移除手工数据源存在性扫描，保持其余字段与输出顺序不变。
- [x] T36 `examples/TCPRoute.yaml`：移除 `spec:` 嵌套与 `spec.` 描述，将 values 结构说明与两份可复制示例改为与元数据同层的扁平 Spec 字段，并将 `useDefaultGateways` 说明更新为空字符串或非法枚举中断。
- [x] T37 `examples/UDPRoute.yaml`：移除 `spec:` 嵌套与 `spec.` 描述，将 values 结构说明与两份可复制示例改为与元数据同层的扁平 Spec 字段，并将 `useDefaultGateways` 说明更新为空字符串或非法枚举中断。
- [x] T38 `examples/TLSRoute.yaml`：移除 `spec:` 嵌套与 `spec.` 描述，将 values 结构说明与两份可复制示例改为与元数据同层的扁平 Spec 字段，并将 `useDefaultGateways` 说明更新为空字符串或非法枚举中断。
- [x] T39 `examples/README.md`：更新 `gateway-api.routing.httpRoute`、`gateway-api.routing.grpcRoute`、`gateway-api.routing.tcpRoute`、`gateway-api.routing.udpRoute`、`gateway-api.routing.tlsRoute` 注意事项，改为扁平字段描述并更新 `useDefaultGateways` 说明为缺失或 `null` 时省略、空字符串、仅空白字符串或非法枚举中断。
- [x] T40 `templates/extensions/gateway-api/Definitions/_AllowedListeners.tpl`：移除 `fromYaml` 解析成功后重复的 `kindIs "map"` 检查，保持输出与失败边界。
- [x] T41 `templates/extensions/gateway-api/Definitions/_GatewayBackendTLS.tpl`：移除 `fromYaml` 解析成功后重复的 `kindIs "map"` 检查，保持输出与失败边界。
- [x] T42 `templates/extensions/gateway-api/Definitions/_HTTPRequestMirrorFilter.tpl`：移除 `backendRef` 与 `fraction` 的 `fromYaml` 解析成功后重复 `kindIs "map"` 检查，保持输出与失败边界。
- [x] T43 `templates/extensions/gateway-api/Definitions/_TLSConfig.tpl`：移除 `fromYaml` 解析成功后重复的 `kindIs "map"` 检查，保持输出与失败边界。
- [x] T44 `templates/extensions/gateway-api/Definitions/_LabelSelector.tpl`：删除冗余模板 `gateway-api.definitions.labelSelector`，移除 Gateway API 私有 LabelSelector 包装。

## 验证

- [x] V1 `/tmp/sd-kube-chart/fix-gateway-api/` 最小 application Chart：以扁平 Spec 字段最小输入分别渲染 HTTPRoute、GRPCRoute、TCPRoute、TLSRoute、UDPRoute，省略 `useDefaultGateways` 时渲染成功且不输出该字段；真实模板依赖、仅入口模板与 values 为 fixture。
- [x] V2 `/tmp/sd-kube-chart/fix-gateway-api/`：以 `examples/*.yaml` 末尾示例渲染十个 gateway-api 顶层资源，并分别对五个路由资源传入任意大小写 `all`、`none`，渲染成功且 `useDefaultGateways` 输出 `All`、`None`；真实模板依赖。
- [x] V3 `/tmp/sd-kube-chart/fix-gateway-api/`：对五个路由资源经 `.Context` 注入 `useDefaultGateways: ""` 与仅空白字符串时中断（显式空字符串不允许），注入 `null` 与省略时输出不含该字段，非法枚举与非字符串类型中断；真实模板依赖。
- [x] V4 `/tmp/sd-kube-chart/fix-gateway-api/`：覆盖直白化重构涉及的 HTTPRouteFilter、GRPCRouteFilter、ListenerFilter、HTTPRouteRule、BackendRef、ParentReference 与各定义模板的合法渲染与既有失败边界（互斥、枚举、数组元素、简写归一化），输出与失败原因保持不变；真实模板依赖。
- [x] V5 `/tmp/sd-kube-chart/fix-gateway-api/`：以更新后的 `examples/TCPRoute.yaml`、`examples/UDPRoute.yaml`、`examples/TLSRoute.yaml` 示例 values 渲染对应资源，全部成功且输出包含固定 `apiVersion`、`kind`、`metadata` 与 `spec`；真实模板依赖。
- [x] V6 `/tmp/sd-kube-chart/fix-gateway-api/`：覆盖 Gateway API v1.7 官方约束补全场景，渲染 HTTPRouteTimeouts、FrontendTLSValidation 与 BackendObjectReference 消费模板，验证 backendRequest 不大于 request、ClusterTrustBundle 引用不设置 namespace、XBackend 引用不设置 port 的成功场景与对应失败场景；真实模板依赖。
- [x] V7 `/tmp/sd-kube-chart/fix-gateway-api/`：验证 `routeNamespaces` 与 `listenerNamespaces` 的 `selector` 经原生 `definitions.labelSelector` 渲染，覆盖 `matchExpressions` 原生对象与字符串简写、`matchLabels` 必填非空、缺失 `matchLabels` 中断、空 `selector` 输出 `{}`、`from` 为 `Selector` 时缺少 `selector` 中断；真实模板依赖。
