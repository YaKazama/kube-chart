# Gateway API HTTPRoute 任务

## 实施

- [x] T1 `templates/base/_env.tpl`：新增 `GATEWAY.HTTP_ROUTE` 常量块，按设计锁定 `FILTER_ARROW`、`PATH_MODIFIER`、`REDIRECT`、`URL_REWRITE`、`RETRY`、`CORS_ORIGIN`、`AUTH_PATH` 的精确 source，保持既有常量不变。
- [x] T2 `templates/extensions/gateway-api/Definitions/_HTTPPathMatch.tpl`：新增 `gateway-api.definitions.httpPathMatch` 与 `.normalize`，实现 type/value 校验、路径约束及 `[type] [value]` 简写解析。
- [x] T3 `templates/extensions/gateway-api/Definitions/_HTTPPathModifier.tpl`：新增 `gateway-api.definitions.httpPathModifier` 与 `.normalize`，实现 type 枚举、替换字段互斥与 `@<type>[<value>]` 解析。
- [x] T4 `templates/extensions/gateway-api/Definitions/_HTTPHeaderMatch.tpl`：新增 `gateway-api.definitions.httpHeaderMatch` 与 `.normalize`，实现 type/name/value 校验及 `[type] <name=value>` 简写解析。
- [x] T5 `templates/extensions/gateway-api/Definitions/_HTTPQueryParamMatch.tpl`：新增 `gateway-api.definitions.httpQueryParamMatch` 与 `.normalize`，实现 type/name/value 校验与 query 长度限制及简写解析。
- [x] T6 `templates/extensions/gateway-api/Definitions/_HTTPRequestRedirectFilter.tpl`：新增 `gateway-api.definitions.httpRequestRedirectFilter` 与 `.normalize`，实现 scheme/hostname/path/port/statusCode 顺序校验与简写解析。
- [x] T7 `templates/extensions/gateway-api/Definitions/_HTTPURLRewriteFilter.tpl`：新增 `gateway-api.definitions.httpURLRewriteFilter` 与 `.normalize`，实现 hostname/path 顺序校验与简写解析。
- [x] T8 `templates/extensions/gateway-api/Definitions/_GRPCAuthConfig.tpl`：新增 `gateway-api.definitions.grpcAuthConfig`，实现 `allowedHeaders` 数组或空格/逗号字符串归一化、上限与渲染。
- [x] T9 `templates/extensions/gateway-api/Definitions/_HTTPAuthConfig.tpl`：新增 `gateway-api.definitions.httpAuthConfig`，实现 `path` 校验、`allowedHeaders`/`allowedResponseHeaders` 双输入与控制头拒绝。
- [x] T10 `templates/extensions/gateway-api/Definitions/_ForwardBodyConfig.tpl`：新增 `gateway-api.definitions.forwardBodyConfig`，实现 `maxSize` 非负整数校验、显式 0 保留与渲染。
- [x] T11 `templates/extensions/gateway-api/Definitions/_HTTPCORSFilter.tpl`：新增 `gateway-api.definitions.httpCORSFilter`，实现六字段顺序、列表字段数组/字符串双输入、枚举与数量上限。
- [x] T12 `templates/extensions/gateway-api/Definitions/_HTTPExternalAuthFilter.tpl`：新增 `gateway-api.definitions.httpExternalAuthFilter`，实现 protocol/backendRef/grpc/http/forwardBody 顺序、grpc/http 互斥与简写拒绝。
- [x] T13 `templates/extensions/gateway-api/Definitions/_HTTPRouteTimeouts.tpl`：新增 `gateway-api.definitions.httpRouteTimeouts` 与 `.normalize`，实现 Duration 校验、字段顺序与两段简写。
- [x] T14 `templates/extensions/gateway-api/Definitions/_HTTPRouteRetry.tpl`：新增 `gateway-api.definitions.httpRouteRetry` 与 `.normalize`，实现 codes/attempts/backoff 校验、输出顺序与简写解析。
- [x] T15 `templates/extensions/gateway-api/Definitions/_HTTPRouteFilter.tpl`：新增 `gateway-api.definitions.httpRouteFilter` 与 `.normalize`，实现八种 type 归一化、配置唯一匹配、子模板委托及 CORS/ExternalAuth 简写显式中断。
- [x] T16 `templates/extensions/gateway-api/Definitions/_HTTPBackendRef.tpl`：新增 `gateway-api.definitions.httpBackendRef` 与 `.normalize`，复用 backendRef 基础字段与过滤器数组/简写分组，落实 16/4 项上限。
- [x] T17 `templates/extensions/gateway-api/Definitions/_HTTPRouteMatch.tpl`：新增 `gateway-api.definitions.httpRouteMatch`，实现 path/headers/queryParams/method 顺序处理与对象/简写混写。
- [x] T18 `templates/extensions/gateway-api/Definitions/_HTTPRouteRule.tpl`：新增 `gateway-api.definitions.httpRouteRule`，实现规则字段顺序、名称校验及各子结构/简写委托。
- [x] T19 `templates/extensions/gateway-api/Routing/_HTTPRouteSpec.tpl`：新增 `gateway-api.routing.httpRouteSpec`，实现 parentRefs/useDefaultGateways/hostnames/rules 顺序处理、父引用一致性去重与上限。
- [x] T20 `templates/extensions/gateway-api/Routing/_HTTPRoute.tpl`：新增 `gateway-api.routing.httpRoute`，实现固定 apiVersion/kind、扁平输入、metadata 与 spec 装配、状态忽略及身份控制。

## 验证

- [x] V1 `HTTPRoute 资源与顶层渲染 / HTTPRouteSpec`：在 `/tmp/sd-kube-chart/gateway-api-http-route/chart` 装载真实模板，以最小有效 values 执行 `/opt/homebrew/bin/helm template http-route /tmp/sd-kube-chart/gateway-api-http-route/chart -f /tmp/sd-kube-chart/gateway-api-http-route/values-min.yaml`，确认固定 apiVersion/kind、metadata、spec 与无 status；以空 spec、非法 metadata values 执行并确认退出码非 0 且报错含对应模板前缀。真实依赖为仓库模板与 values fixture。
- [x] V2 `HTTPRouteSpec 父引用、默认网关与主机名 / 规则集合`：使用父引用对象与简写混写、重复选择、选择冲突、useDefaultGateways 大小写、hostnames 归一化/IP 与 rules 元素/名称重复等 values 执行 `helm template`，确认成功场景输出符合预期、非法场景退出码非 0。真实依赖为仓库模板与 values fixture。
- [x] V3 `HTTPRouteMatch 与匹配简写`：覆盖 path 对象与 `[type] [value]`、headers/queryParams 对象与 `[type] <name=value>`、method 枚举及非法路径/超长/缺 `=`/非法枚举 values，执行 `helm template` 核对归一化结果与失败边界。真实依赖为仓库模板与 values fixture。
- [x] V4 `HTTPRouteFilter / Redirect / URLRewrite / PathModifier`：覆盖八种原生过滤器、八字段互斥与错配、header modifier/mirror/redirect/urlRewrite/extensionRef 简写、CORS/ExternalAuth 简写显式中断、路径修饰双字段冲突与非法段，执行 `helm template` 核对输出与退出码。真实依赖为仓库模板与 values fixture。
- [x] V5 `HTTPCORSFilter / HTTPExternalAuthFilter`：覆盖 CORS 四列表字段数组与字符串、allowMethods 枚举、allowCredentials 显式 false、maxAge，externalAuth protocol/backendRef/grpc 字符串/http 列表/forwardBody 标量与对象、grpc/http 互斥、非法控制头，执行 `helm template` 核对结果。真实依赖为仓库模板与 values fixture。
- [x] V6 `HTTPBackendRef / HTTPRouteTimeouts / HTTPRouteRetry / SessionPersistence`：覆盖 backendRef 对象与简写、Service 端口必填、weight 0、filters 4/16 项边界，timeouts/retry 对象与简写、Duration/状态码、attempts 0、codes 范围，sessionPersistence 对象与 Cookie/Header 简写，执行 `helm template` 核对结果与失败。真实依赖为仓库模板与 values fixture。
- [x] V7 `集合归一化与数量上限 / 字段顺序与失败中断`：覆盖各数组去重与对应上限（32/16/64/9/4 等）、空集合省略、顶层字段顺序与错误前缀，执行 `helm template` 确认超限与非法输入退出码非 0、有效输出符合预期。真实依赖为仓库模板与 values fixture。
