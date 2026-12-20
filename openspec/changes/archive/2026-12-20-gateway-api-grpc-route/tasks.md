# Gateway API GRPCRoute 模板任务

## 实施

- [x] T1 `templates/base/_env.tpl`：在 `GATEWAY` 下新增 `GRPC_ROUTE` 常量子树，覆盖 `HEADER_MATCH`、`FILTER_ARROW`、`FILTER_ACTION`、`FILTER_MIRROR`、`BACKEND_REF_FILTERS`、`HEADER_PAIR`、`SESSION_PERSISTENCE_COOKIE`、`SESSION_PERSISTENCE_HEADER`、`HEADER_NAME` 与 `DURATION`。
- [x] T2 `templates/extensions/gateway-api/Definitions/_HTTPHeader.tpl`：新增 `gateway-api.definitions.httpHeader`，校验并渲染 Gateway API HTTPHeader 的 `name` 与 `value`。
- [x] T3 `templates/extensions/gateway-api/Definitions/_GRPCMethodMatch.tpl`：新增 `gateway-api.definitions.grpcMethodMatch` 与 `.normalize`，处理 `type` 枚举、`service`/`method` 长度与至少一个非空约束及简写解析。
- [x] T4 `templates/extensions/gateway-api/Definitions/_GRPCHeaderMatch.tpl`：新增 `gateway-api.definitions.grpcHeaderMatch` 与 `.normalize`，处理 `type` 枚举、header 名称与值校验及 `[type] <name=value>` 解析。
- [x] T5 `templates/extensions/gateway-api/Definitions/_GRPCRouteMatch.tpl`：新增 `gateway-api.definitions.grpcRouteMatch`，处理 `method` 形态分派与 `headers` 数组清洗、上限和委托。
- [x] T6 `templates/extensions/gateway-api/Definitions/_HTTPHeaderFilter.tpl`：新增 `gateway-api.definitions.httpHeaderFilter` 与 `.normalize`，处理 `set`/`add`/`remove` 数组、上限、header 名称互斥及动作简写解析。
- [x] T7 `templates/extensions/gateway-api/Definitions/_HTTPRequestMirrorFilter.tpl`：新增 `gateway-api.definitions.httpRequestMirrorFilter` 与 `.normalize`，处理 `backendRef`、`percent`/`fraction` 互斥与范围及 `#` 后缀简写解析。
- [x] T8 `templates/extensions/gateway-api/Definitions/_GRPCRouteFilter.tpl`：新增 `gateway-api.definitions.grpcRouteFilter` 与 `.normalize`，处理 `type` 枚举、四字段互斥与对应关系、过滤器数组清洗上限及四种简写分派。
- [x] T9 `templates/extensions/gateway-api/Definitions/_SessionPersistence.tpl`：新增 `gateway-api.definitions.sessionPersistence` 与 `.normalize`，处理 Duration、`type` 枚举、`cookie`/`header` 互斥、`Permanent` timeout 约束及两种简写解析。
- [x] T10 `templates/extensions/gateway-api/Definitions/_GRPCBackendRef.tpl`：新增 `gateway-api.definitions.grpcBackendRef` 与 `.normalize`，复用 `backendRef` 渲染基础字段并处理内嵌 `filters (...)` 最多 4 组与原生 `filters` 数组。
- [x] T11 `templates/extensions/gateway-api/Definitions/_GRPCRouteRule.tpl`：新增 `gateway-api.definitions.grpcRouteRule`，编排 `name`、`matches`、`filters`、`backendRefs`、`sessionPersistence` 的清洗、上限、匹配与委托。
- [x] T12 `templates/extensions/gateway-api/Routing/_GRPCRouteSpec.tpl`：新增 `gateway-api.routing.grpcRouteSpec`，处理 `parentRefs`、`useDefaultGateways`、`hostnames`、`rules` 与规则名称唯一性。
- [x] T13 `templates/extensions/gateway-api/Routing/_GRPCRoute.tpl`：新增 `gateway-api.routing.grpcRoute`，固定资源身份并委托 `definitions.objectMeta` 与 `gateway-api.routing.grpcRouteSpec` 渲染。

## 验证

- [x] V1 `GRPCRoute 资源入口与扁平 Spec 渲染`：在最小 application Chart 中通过 `helm template` 渲染最小有效扁平输入、嵌套 `spec` 输入、空 `spec` 与缺 `name` 输入；预期最小输入输出固定 `apiVersion`/`kind`/`metadata`/`spec` 且无 `status`，嵌套或空 `spec` 及缺 `name` 中断。加载真实 `templates/base`、`definitions.objectMeta` 与新建模板，不使用 fixture 替代。
- [x] V2 `GRPCRouteSpec 顶层字段`：渲染 `parentRefs` 原生/字符串混写与冲突、`useDefaultGateways` 枚举归一与非法值、`hostnames` 去空去重/小写/通配符/IP/16 项上限、`rules` 非数组与 16 项上限；预期按规格渲染或中断。加载真实新模板与 `base.env`。
- [x] V3 `GRPCRouteRule 与 matches`：渲染 `rule.name` 归一化与重复、`matches` 64 项上限、`method` 对象与字符串等价/至少一个非空/段数非法、`headers` 对象与字符串等价/名称值校验/16 项上限；预期等价与失败边界符合规格。加载真实新模板与 `base.env`。
- [x] V4 `GRPCRouteFilter 与过滤配置`：渲染四种原生 filter 与字符串简写等价、`type`/字段互斥、HTTPHeaderFilter `set`/`add`/`remove` 与冲突、RequestMirror `percent`/`fraction` 互斥与范围、ExtensionRef、`filters` 16 项上限及非法格式；预期通过或中断。加载真实新模板与 `base.env`。
- [x] V5 `GRPCBackendRef 与 backendRefs`：渲染原生与字符串 backendRef 等价（含 `weight`、内嵌 `filters` 1～4 组与 5 组失败）、Service `port` 必填、`group`/`kind`/`name`/`namespace`/`weight` 校验、`backendRefs` 去空去重与 16 项上限；预期通过或中断。加载真实新模板与 `base.env`。
- [x] V6 `SessionPersistence`：渲染原生与 Cookie/Header 简写等价、未设置省略、`cookie`/`header` 互斥、`type`/`lifetimeType` 归一化、Duration 格式、`Permanent` 缺少 `absoluteTimeout`、可选段为空与非法格式；预期通过或中断。加载真实新模板与 `base.env`。
- [x] V7 正则边界：使用真实 `base.env` 覆盖 `HEADER_MATCH`、`FILTER_ARROW`、`FILTER_ACTION`、`FILTER_MIRROR`、`BACKEND_REF_FILTERS`、`HEADER_PAIR`、`SESSION_PERSISTENCE_COOKIE`、`SESSION_PERSISTENCE_HEADER`、`HEADER_NAME` 与 `DURATION` 的典型匹配、可选段为空、嵌套括号、尾随空段、非法字符串与非法输入类型；预期按规格渲染或中断。
