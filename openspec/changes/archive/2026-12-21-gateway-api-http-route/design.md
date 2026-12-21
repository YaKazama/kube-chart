# Gateway API HTTPRoute 设计

## 技术目标

- capability：`gateway-api.routing.httpRoute`
- artifact-type：Helm library Chart 模板（Gateway API HTTPRoute）
- target：`templates/extensions/gateway-api/Routing/_HTTPRoute.tpl`

## 设计决策

### Decision: 模板布局与命名

- requirements：`HTTPRoute 资源与顶层渲染`、`SessionPersistence 与共享定义复用`
- choice：资源与 Spec 放入 `templates/extensions/gateway-api/Routing/`，共享结构放入同项目 `Definitions/`；模板名分别使用 `gateway-api.routing.*` 与 `gateway-api.definitions.*`，文件名使用官方结构名。
- rationale：符合 Gateway API 目录分组规则及既有 GRPCRoute 布局。

### Decision: 顶层资源与扁平输入

- requirements：`HTTPRoute 资源与顶层渲染`、`HTTPRouteSpec 父引用、默认网关与主机名`
- choice：固定输出 `gateway.networking.k8s.io/v1` `HTTPRoute`；输入按 ObjectMeta 与 HTTPRouteSpec 字段同层读取，委托 `definitions.objectMeta` 与 `gateway-api.routing.httpRouteSpec`，不输出 `status`。
- rationale：复用既有资源模板的扁平输入与身份隔离模式。

### Decision: HTTPRouteSpec 字段处理

- requirements：`HTTPRouteSpec 父引用、默认网关与主机名`、`HTTPRouteSpec 规则集合`
- choice：顺序处理 `parentRefs`、`useDefaultGateways`、`hostnames`、`rules`；parentRefs 复用 ParentReference 归一化并做同父选择字段一致性与去重；useDefaultGateways 枚举归一化；hostnames 去空白、转小写并校验 Hostname/非 IP；rules 委托 httpRouteRule 并校验名称唯一。
- rationale：与官方字段表和 GRPCRouteSpec 既有规则保持一致。

### Decision: 多类型字段归一化

- requirements：`HTTPRouteRule 字段`、`HTTPRouteMatch 与匹配简写`、`HTTPRouteFilter 字符串简写`、`HTTPRouteTimeouts 与 HTTPRouteRetry`
- choice：先用 `base.get` 取值并经 `fromYaml` 区分有效对象与字符串；对象直接进入结构校验，字符串经 `base.string.normalize` 与 `trim` 后全量匹配简写表达式；可选字段空白省略，不匹配即失败；path 的 Exact/PathPrefix 值须以 `/` 开头且不含 `//`。
- rationale：遵循既有模板的多类型字段归一化模式与 `base.string.normalize` 约定。

### Decision: 数组清洗与上限

- requirements：`集合归一化与数量上限`
- choice：数组经 `fromYamlArray` 恢复并排除解析错误；对象或字符串元素的数组拒绝空白字符串、空对象与 `null`；归一化去重后检查上限，清洗为空的可选数组省略。
- rationale：符合既有数组清洗约定及官方 MaxItems 约束。

### Decision: 过滤器类型互斥

- requirements：`HTTPRouteFilter 原生对象与类型互斥`
- choice：`HTTPRouteFilter` 校验 `type` 为八种官方枚举之一；八个配置字段仅统计有非空渲染结果的项，必须恰有一项且与 `type` 对应；其余配置字段为空时忽略。
- rationale：直接实现规格的互斥唯一约束并与 GRPCRouteFilter 模式一致。

### Decision: 过滤器简写分派

- requirements：`HTTPRouteFilter 字符串简写`
- choice：使用新常量 `GATEWAY.HTTP_ROUTE.FILTER_ARROW` 捕获类型与配置；按类型分派到既有或新增归一化模板；`CORS`、`ExternalAuth` 显式中断，未知类型或非法配置中断。
- rationale：简写解析归属过滤器模板，复用既有子能力避免重复实现。

### Decision: 路径修饰互斥

- requirements：`HTTPPathModifier 与路径简写`
- choice：`HTTPPathModifier` 校验 `type` 必填枚举；`replaceFullPath` 与 `replacePrefixMatch` 非空时互斥；简写 `@<type>[<value>]` 由独立归一化模板解析并映射到对应字段。
- rationale：将嵌套结构解析留在其拥有者模板中，满足互斥边界。

### Decision: 重定向与改写简写

- requirements：`HTTPRequestRedirectFilter 与 HTTPURLRewriteFilter`
- choice：重定向简写由新常量捕获可选 scheme、hostname、path 段、port 与 statusCode；改写简写捕获 hostname 与 path 段；path 段委托 `httpPathModifier.normalize`，其余字段按官方范围校验。
- rationale：统一解析入口并复用路径修饰与既有地址校验规则。

### Decision: CORS 过滤器

- requirements：`HTTPCORSFilter`
- choice：CORS 六字段按官方顺序处理；四个列表字段接受数组或空格/逗号分隔字符串，拆分后清洗去重；`allowMethods` 用枚举归一化；`allowCredentials` 用 boolean 归一化并保留显式 `false`；`maxAge` 校验 ≥1。
- rationale：满足原生与抽象字符串双输入并直接复用基础归一化能力。

### Decision: ExternalAuth 过滤器

- requirements：`HTTPExternalAuthFilter`
- choice：`protocol` 必填枚举，`backendRef` 复用 BackendObjectReference 字段并拒绝简写 `#weight`；`grpc` 与 `http` 非空互斥；`grpc` 字符串映射到 `allowedHeaders`；`forwardBody` 标量整数映射为 `maxSize`；拒绝响应控制头。
- rationale：覆盖官方校验、互斥边界与安全拒绝清单。

### Decision: HTTPBackendRef

- requirements：`HTTPBackendRef 与后端简写`
- choice：对象先委托 `backendRef` 渲染基础字段，再处理最多 16 项 `filters`；字符串基础引用委托 `backendRef.normalize`，`filters (...)` 关键字后按逗号拆出最多 4 组并逐组归一化。
- rationale：复用既有 BackendRef 能力，仅补充 HTTP 过滤器边界。

### Decision: 时间与重试

- requirements：`HTTPRouteTimeouts 与 HTTPRouteRetry`
- choice：`timeouts` 简写按空格/逗号最多两段映射 `request`、`backendRequest`；`retry` 简写识别可选 `attempts`、`backoff` 与必填 `codes (...)`，输出按 `codes`、`attempts`、`backoff` 排序；显式 `0` 保留。
- rationale：保持官方字段顺序并同时支持对象与结构化简写。

### Decision: 共享定义与复用

- requirements：`SessionPersistence 与共享定义复用`
- choice：`sessionPersistence`、`parentRefs`、`backendRefs` 基础字段、`requestHeaderModifier`、`responseHeaderModifier`、`requestMirror`、`extensionRef` 直接调用既有模板，不复制其校验与渲染逻辑。
- rationale：保持单一实现来源并维持既有失败与输出契约。

### Decision: 正则常量集中

- requirements：`HTTPRouteFilter 字符串简写`、`HTTPRequestRedirectFilter 与 HTTPURLRewriteFilter`、`HTTPRouteTimeouts 与 HTTPRouteRetry`、`HTTPCORSFilter`、`HTTPExternalAuthFilter`
- choice：新增正则统一放入 `base.env` 的 `GATEWAY.HTTP_ROUTE` 块；既有通用表达式直接复用；业务模板只读取锁定键并用 `mustRegex*` 提取。
- rationale：遵循项目正则契约，避免内联或复制表达式。

### Decision: 字段顺序与失败前缀

- requirements：`字段顺序与失败中断`
- choice：每个结构模板按官方字段表顺序逐字段取值、处理并渲染；校验失败使用拥有该逻辑的模板前缀 `[<模板名>]` 中断渲染；不注入官方默认值。
- rationale：保持源码与处理顺序一致，失败定位明确。

## 依赖契约

### Dependency: `base.get`

- availability：existing
- source：`templates/base/_get.tpl`
- operation：consume
- input：`list <上下文> <字段路径> [(dict "required" ...)]` 的既有契约
- output：YAML 字符串；按契约返回空输出或中断
- ownership：负责来源优先级、别名、必填与类型转换

### Dependency: `base.field`

- availability：existing
- source：`templates/base/_field.tpl`
- operation：consume
- input：`list <key> <value> [渲染模板] [允许值列表]`
- output：按既有规则输出 YAML 字段片段或中断
- ownership：负责字段渲染、枚举校验与结构化输出

### Dependency: `base.map`、`base.slice`、`base.string`、`base.bool`、`base.int`、`base.signedInt`

- availability：existing
- source：`templates/base/_types.tpl`
- operation：consume
- input：对应标量、map 或 slice
- output：对应 YAML/标量文本或中断
- ownership：负责类型门禁与序列化

### Dependency: `base.string.normalize`、`base.string.enum`、`base.rawString`、`base.isFromYamlError`、`base.isFromYamlArrayError`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- input：YAML 标量文本、枚举值列表、字符串或解析结果
- output：规范字符串、布尔判定或中断
- ownership：负责标量解码、枚举归一化与 YAML 解析错误识别

### Dependency: `base.scalar.int`、`base.scalar.bool`

- availability：existing
- source：`templates/base/_scalar.tpl`
- operation：consume
- input：`base.get` 原始文本或兼容标量
- output：整数文本、布尔文本或空字符串
- ownership：负责 YAML 标量类型归一化

### Dependency: `base.int.range`、`base.port`

- availability：existing
- source：`templates/base/_validate.tpl`
- operation：consume
- input：数值与上下限；端口值
- output：校验通过的 int 或中断
- ownership：负责数值闭区间与端口 1～65535 校验

### Dependency: `base.slice.cleanup`

- availability：existing
- source：`templates/base/_collection.tpl`
- operation：consume
- input：`list <数据> <拆分正则> ...` 既有契约
- output：拆分、去空、去重后的数组
- ownership：负责空格/逗号列表拆分与清洗

### Dependency: `base.namespace`

- availability：existing
- source：`templates/base/_k8s.tpl`
- operation：consume
- input：当前上下文 map
- output：当前命名空间字符串
- ownership：负责计算本地命名空间默认值

### Dependency: `base.env`

- availability：existing
- source：`templates/base/_env.tpl`
- operation：update
- input：新增 `GATEWAY.HTTP_ROUTE` 常量块，精确键与运行时 source：`FILTER_ARROW`=`^\s*(?i:(RequestHeaderModifier|ResponseHeaderModifier|RequestMirror|RequestRedirect|URLRewrite|CORS|ExternalAuth|ExtensionRef))\s*->\s*(.+?)\s*$`；`PATH_MODIFIER`=`^\s*@(?i:(ReplaceFullPath|ReplacePrefixMatch))\[([^\]]*)\]\s*$`；`REDIRECT`=`^\s*(?:(?i:(https?)):)?([^@\[\]#:\s]*)(@[A-Za-z]+\[[^\]]*\])?(?::([0-9]+))?(?:#([0-9]+))?\s*$`；`URL_REWRITE`=`^\s*([^@\[\]\s:]*)(@[A-Za-z]+\[[^\]]*\])?\s*$`；`RETRY`=`^\s*(?:([^,\s()]+)[,\s]+)?(?:([^,\s()]+)[,\s]+)?(?i:codes)[,\s]*\(([^()]*)\)\s*$`；`CORS_ORIGIN`=`(^\*$)|(^(http(s)?):\/\/(((\*\.)?([a-zA-Z0-9\-]+\.)*[a-zA-Z0-9-]+|\*)(:([0-9]{1,5}))?)$)`；`AUTH_PATH`=`^(?:[-A-Za-z0-9/._~!$&'()*+,;=:@]|[%][0-9a-fA-F]{2})+$`
- output：可由 `fromYaml` 解析的常量 Map，保留既有键
- ownership：只维护静态常量；调用层：`GATEWAY.HTTP_ROUTE.FILTER_ARROW`→`_HTTPRouteFilter.tpl`，`GATEWAY.HTTP_ROUTE.PATH_MODIFIER`→`_HTTPPathModifier.tpl`，`GATEWAY.HTTP_ROUTE.REDIRECT`→`_HTTPRequestRedirectFilter.tpl`，`GATEWAY.HTTP_ROUTE.URL_REWRITE`→`_HTTPURLRewriteFilter.tpl`，`GATEWAY.HTTP_ROUTE.RETRY`→`_HTTPRouteRetry.tpl`，`GATEWAY.HTTP_ROUTE.CORS_ORIGIN`→`_HTTPCORSFilter.tpl`，`GATEWAY.HTTP_ROUTE.AUTH_PATH`→`_HTTPAuthConfig.tpl`；复用既有键及调用层：`GATEWAY.GRPC_ROUTE.HEADER_MATCH`→`_HTTPHeaderMatch.tpl`/`_HTTPQueryParamMatch.tpl`，`GATEWAY.GRPC_ROUTE.FILTER_ACTION`/`GATEWAY.GRPC_ROUTE.HEADER_PAIR`→既有 `_HTTPHeaderFilter.tpl`（经 `_HTTPRouteFilter.tpl` 调用），`GATEWAY.GRPC_ROUTE.FILTER_MIRROR`→既有 `_HTTPRequestMirrorFilter.tpl`，`GATEWAY.GRPC_ROUTE.BACKEND_REF_FILTERS`→`_HTTPBackendRef.tpl`，`GATEWAY.GRPC_ROUTE.DURATION`→`_HTTPRouteTimeouts.tpl`/`_HTTPRouteRetry.tpl`/既有 `_SessionPersistence.tpl`，`GATEWAY.GRPC_ROUTE.HEADER_NAME`→`_HTTPHeaderMatch.tpl`/`_HTTPQueryParamMatch.tpl`/`_HTTPCORSFilter.tpl`/既有 `_HTTPHeader.tpl`，`GATEWAY.PARENT_REFERENCE`→既有 `_ParentReference.tpl`，`GATEWAY.BACKEND_REF`→既有 `_BackendRef.tpl`，`GATEWAY.SECTION_NAME`→`_HTTPRouteRule.tpl`，`GATEWAY.HOSTNAME`→`_HTTPRouteSpec.tpl`，`GATEWAY.BACKEND_TLS_POLICY.PRECISE_HOSTNAME`→`_HTTPRequestRedirectFilter.tpl`/`_HTTPURLRewriteFilter.tpl`，`GATEWAY.BACKEND_TLS_POLICY.LOCAL_OBJECT_REFERENCE`→既有 `_LocalObjectReference.tpl`，`SPLIT.*`→列表拆分模板，`NET.IPV4`→`_HTTPRouteSpec.tpl`；表达式匹配、捕获与失败由调用模板负责

### Dependency: `definitions.objectMeta`

- availability：existing
- source：`templates/api-resources/Definitions/_ObjectMeta.tpl`
- operation：consume
- input：当前上下文 map
- output：ObjectMeta YAML map；非法或空时中断
- ownership：负责名称、命名空间、标签与注解渲染

### Dependency: `gateway-api.definitions.parentReference`、`gateway-api.definitions.parentReference.normalize`

- availability：existing
- source：`templates/extensions/gateway-api/Definitions/_ParentReference.tpl`
- operation：consume
- input：ParentReference 对象 map；`dict "key" ... "value" ...` 字符串简写
- output：ParentReference YAML 字段片段；简写归一化 map
- ownership：负责 ParentReference 字段校验与引用语法解析

### Dependency: `gateway-api.definitions.backendRef`、`gateway-api.definitions.backendRef.normalize`

- availability：existing
- source：`templates/extensions/gateway-api/Definitions/_BackendRef.tpl`
- operation：consume
- input：BackendRef 对象 map；`dict "key" ... "value" ...` 字符串简写
- output：BackendRef YAML 字段片段；简写归一化 map
- ownership：负责基础引用字段校验与引用语法解析

### Dependency: `gateway-api.definitions.httpHeaderFilter`、`gateway-api.definitions.httpHeaderFilter.normalize`

- availability：existing
- source：`templates/extensions/gateway-api/Definitions/_HTTPHeaderFilter.tpl`
- operation：consume
- input：HTTPHeaderFilter 对象 map；`dict "key" ... "action" ... "value" ...`
- output：HTTPHeaderFilter YAML 字段片段或空内容；简写归一化 map
- ownership：负责 set/add/remove 校验、去重与渲染

### Dependency: `gateway-api.definitions.httpRequestMirrorFilter`、`gateway-api.definitions.httpRequestMirrorFilter.normalize`

- availability：existing
- source：`templates/extensions/gateway-api/Definitions/_HTTPRequestMirrorFilter.tpl`
- operation：consume
- input：HTTPRequestMirrorFilter 对象 map；`dict "key" ... "value" ...` 简写
- output：HTTPRequestMirrorFilter YAML 字段片段；简写归一化 map
- ownership：负责镜像后端、percent 与 fraction 校验与渲染

### Dependency: `gateway-api.definitions.sessionPersistence`、`gateway-api.definitions.sessionPersistence.normalize`

- availability：existing
- source：`templates/extensions/gateway-api/Definitions/_SessionPersistence.tpl`
- operation：consume
- input：SessionPersistence 对象 map；`dict "key" ... "value" ...` 简写
- output：SessionPersistence YAML 字段片段或空内容；简写归一化 map
- ownership：负责会话保持字段校验、互斥与渲染

### Dependency: `gateway-api.definitions.localObjectReference`、`gateway-api.definitions.localObjectReference.normalize`

- availability：existing
- source：`templates/extensions/gateway-api/Definitions/_LocalObjectReference.tpl`
- operation：consume
- input：LocalObjectReference 对象 map；`dict "key" ... "value" ...` 简写
- output：LocalObjectReference YAML 字段片段；简写归一化 map
- ownership：负责 group/kind/name 校验与简写解析

### Dependency: `gateway-api.routing.httpRoute`

- availability：unavailable
- source：无
- operation：add
- input：当前上下文 map，含 ObjectMeta 与 HTTPRouteSpec 扁平字段
- output：HTTPRoute YAML 字符串；metadata 或 spec 空/非法时中断
- ownership：固定 apiVersion/kind、身份控制键、metadata 与 spec 装配；不处理 status

### Dependency: `gateway-api.routing.httpRouteSpec`

- availability：unavailable
- source：无
- operation：add
- input：当前上下文 map，可含 parentRefs、useDefaultGateways、hostnames、rules
- output：HTTPRouteSpec YAML 字段片段；全部未产生输出时返回空内容；非法时中断
- ownership：负责 Spec 字段顺序、parentRefs 一致性去重、useDefaultGateways 枚举、hostnames 校验与 rules 名称唯一/装配

### Dependency: `gateway-api.definitions.httpRouteRule`

- availability：unavailable
- source：无
- operation：add
- input：HTTPRouteRule 对象 map
- output：HTTPRouteRule YAML 字段片段；非法时中断
- ownership：负责规则字段顺序、名称校验、规则内数组委托与简写入口

### Dependency: `gateway-api.definitions.httpRouteMatch`

- availability：unavailable
- source：无
- operation：add
- input：HTTPRouteMatch 对象 map
- output：HTTPRouteMatch YAML 字段片段；非法时中断
- ownership：负责 path/headers/queryParams/method 处理及匹配数组委托

### Dependency: `gateway-api.definitions.httpPathMatch`、`gateway-api.definitions.httpPathMatch.normalize`

- availability：unavailable
- source：无
- operation：add
- input：HTTPPathMatch 对象 map；`dict "key" ... "value" ...` 简写
- output：HTTPPathMatch YAML 字段片段；简写 map；非法时中断
- ownership：负责 type/value 校验与 `[type] [value]` 解析

### Dependency: `gateway-api.definitions.httpHeaderMatch`、`gateway-api.definitions.httpHeaderMatch.normalize`

- availability：unavailable
- source：无
- operation：add
- input：HTTPHeaderMatch 对象 map；`dict "key" ... "value" ...` 简写
- output：HTTPHeaderMatch YAML 字段片段；简写 map；非法时中断
- ownership：负责 type/name/value 校验与 `[type] <name=value>` 解析

### Dependency: `gateway-api.definitions.httpQueryParamMatch`、`gateway-api.definitions.httpQueryParamMatch.normalize`

- availability：unavailable
- source：无
- operation：add
- input：HTTPQueryParamMatch 对象 map；`dict "key" ... "value" ...` 简写
- output：HTTPQueryParamMatch YAML 字段片段；简写 map；非法时中断
- ownership：负责 type/name/value 校验与 `[type] <name=value>` 解析

### Dependency: `gateway-api.definitions.httpRouteFilter`、`gateway-api.definitions.httpRouteFilter.normalize`

- availability：unavailable
- source：无
- operation：add
- input：HTTPRouteFilter 对象 map；`dict "key" ... "value" ...` 简写
- output：HTTPRouteFilter YAML 字段片段；简写 map；非法时中断
- ownership：负责 type 枚举、配置字段互斥与简写分派

### Dependency: `gateway-api.definitions.httpRequestRedirectFilter`、`gateway-api.definitions.httpRequestRedirectFilter.normalize`

- availability：unavailable
- source：无
- operation：add
- input：HTTPRequestRedirectFilter 对象 map；`dict "key" ... "value" ...` 简写
- output：HTTPRequestRedirectFilter YAML 字段片段；简写 map；非法时中断
- ownership：负责重定向字段校验与简写解析

### Dependency: `gateway-api.definitions.httpURLRewriteFilter`、`gateway-api.definitions.httpURLRewriteFilter.normalize`

- availability：unavailable
- source：无
- operation：add
- input：HTTPURLRewriteFilter 对象 map；`dict "key" ... "value" ...` 简写
- output：HTTPURLRewriteFilter YAML 字段片段；简写 map；非法时中断
- ownership：负责 URL 改写字段校验与简写解析

### Dependency: `gateway-api.definitions.httpPathModifier`、`gateway-api.definitions.httpPathModifier.normalize`

- availability：unavailable
- source：无
- operation：add
- input：HTTPPathModifier 对象 map；`dict "key" ... "value" ...` 路径段简写
- output：HTTPPathModifier YAML 字段片段；简写 map；非法时中断
- ownership：负责 type 枚举、替换字段互斥与 `@<type>[<value>]` 解析

### Dependency: `gateway-api.definitions.httpCORSFilter`

- availability：unavailable
- source：无
- operation：add
- input：HTTPCORSFilter 对象 map
- output：HTTPCORSFilter YAML 字段片段；非法时中断
- ownership：负责六个 CORS 字段、数组/字符串双输入、上限与校验

### Dependency: `gateway-api.definitions.httpExternalAuthFilter`

- availability：unavailable
- source：无
- operation：add
- input：HTTPExternalAuthFilter 对象 map
- output：HTTPExternalAuthFilter YAML 字段片段；非法时中断
- ownership：负责 protocol、backendRef、grpc/http 互斥与 forwardBody 装配

### Dependency: `gateway-api.definitions.grpcAuthConfig`

- availability：unavailable
- source：无
- operation：add
- input：GRPCAuthConfig 对象 map
- output：GRPCAuthConfig YAML 字段片段或空内容；非法时中断
- ownership：负责 allowedHeaders 数组或字符串列表归一化与渲染

### Dependency: `gateway-api.definitions.httpAuthConfig`

- availability：unavailable
- source：无
- operation：add
- input：HTTPAuthConfig 对象 map
- output：HTTPAuthConfig YAML 字段片段或空内容；非法时中断
- ownership：负责 path、allowedHeaders 与 allowedResponseHeaders 归一化及控制头拒绝

### Dependency: `gateway-api.definitions.forwardBodyConfig`

- availability：unavailable
- source：无
- operation：add
- input：ForwardBodyConfig 对象 map
- output：ForwardBodyConfig YAML 字段片段或空内容；非法时中断
- ownership：负责 maxSize 校验、显式 0 保留与输出

### Dependency: `gateway-api.definitions.httpBackendRef`、`gateway-api.definitions.httpBackendRef.normalize`

- availability：unavailable
- source：无
- operation：add
- input：HTTPBackendRef 对象 map；`dict "key" ... "value" ...` 简写
- output：HTTPBackendRef YAML 字段片段；简写 map；非法时中断
- ownership：负责基础引用复用、filters 数组与简写分组解析

### Dependency: `gateway-api.definitions.httpRouteTimeouts`、`gateway-api.definitions.httpRouteTimeouts.normalize`

- availability：unavailable
- source：无
- operation：add
- input：HTTPRouteTimeouts 对象 map；`dict "key" ... "value" ...` 简写
- output：HTTPRouteTimeouts YAML 字段片段或空内容；简写 map；非法时中断
- ownership：负责 request/backendRequest 顺序、Duration 校验与两段简写解析

### Dependency: `gateway-api.definitions.httpRouteRetry`、`gateway-api.definitions.httpRouteRetry.normalize`

- availability：unavailable
- source：无
- operation：add
- input：HTTPRouteRetry 对象 map；`dict "key" ... "value" ...` 简写
- output：HTTPRouteRetry YAML 字段片段或空内容；简写 map；非法时中断
- ownership：负责 codes/attempts/backoff 校验、字段顺序与简写解析

## 代码边界

### `templates/base/_env.tpl`

- access：write
- operations：在 `GATEWAY` 下新增 `HTTP_ROUTE` 常量块并保持既有键不变
- writable-scopes：`GATEWAY.HTTP_ROUTE`

### `templates/extensions/gateway-api/Routing/_HTTPRoute.tpl`

- access：write
- operations：整文件（新建）
- writable-scopes：整文件（新建）

### `templates/extensions/gateway-api/Routing/_HTTPRouteSpec.tpl`

- access：write
- operations：整文件（新建）
- writable-scopes：整文件（新建）

### `templates/extensions/gateway-api/Definitions/_HTTPRouteRule.tpl`

- access：write
- operations：整文件（新建）
- writable-scopes：整文件（新建）

### `templates/extensions/gateway-api/Definitions/_HTTPRouteMatch.tpl`

- access：write
- operations：整文件（新建）
- writable-scopes：整文件（新建）

### `templates/extensions/gateway-api/Definitions/_HTTPPathMatch.tpl`

- access：write
- operations：整文件（新建）
- writable-scopes：整文件（新建）

### `templates/extensions/gateway-api/Definitions/_HTTPHeaderMatch.tpl`

- access：write
- operations：整文件（新建）
- writable-scopes：整文件（新建）

### `templates/extensions/gateway-api/Definitions/_HTTPQueryParamMatch.tpl`

- access：write
- operations：整文件（新建）
- writable-scopes：整文件（新建）

### `templates/extensions/gateway-api/Definitions/_HTTPRouteFilter.tpl`

- access：write
- operations：整文件（新建）
- writable-scopes：整文件（新建）

### `templates/extensions/gateway-api/Definitions/_HTTPRequestRedirectFilter.tpl`

- access：write
- operations：整文件（新建）
- writable-scopes：整文件（新建）

### `templates/extensions/gateway-api/Definitions/_HTTPURLRewriteFilter.tpl`

- access：write
- operations：整文件（新建）
- writable-scopes：整文件（新建）

### `templates/extensions/gateway-api/Definitions/_HTTPPathModifier.tpl`

- access：write
- operations：整文件（新建）
- writable-scopes：整文件（新建）

### `templates/extensions/gateway-api/Definitions/_HTTPCORSFilter.tpl`

- access：write
- operations：整文件（新建）
- writable-scopes：整文件（新建）

### `templates/extensions/gateway-api/Definitions/_HTTPExternalAuthFilter.tpl`

- access：write
- operations：整文件（新建）
- writable-scopes：整文件（新建）

### `templates/extensions/gateway-api/Definitions/_GRPCAuthConfig.tpl`

- access：write
- operations：整文件（新建）
- writable-scopes：整文件（新建）

### `templates/extensions/gateway-api/Definitions/_HTTPAuthConfig.tpl`

- access：write
- operations：整文件（新建）
- writable-scopes：整文件（新建）

### `templates/extensions/gateway-api/Definitions/_ForwardBodyConfig.tpl`

- access：write
- operations：整文件（新建）
- writable-scopes：整文件（新建）

### `templates/extensions/gateway-api/Definitions/_HTTPBackendRef.tpl`

- access：write
- operations：整文件（新建）
- writable-scopes：整文件（新建）

### `templates/extensions/gateway-api/Definitions/_HTTPRouteTimeouts.tpl`

- access：write
- operations：整文件（新建）
- writable-scopes：整文件（新建）

### `templates/extensions/gateway-api/Definitions/_HTTPRouteRetry.tpl`

- access：write
- operations：整文件（新建）
- writable-scopes：整文件（新建）

### `templates/extensions/gateway-api/Definitions/_ParentReference.tpl`

- access：read
- operations：consume `gateway-api.definitions.parentReference`、`.normalize`

### `templates/extensions/gateway-api/Definitions/_BackendRef.tpl`

- access：read
- operations：consume `gateway-api.definitions.backendRef`、`.normalize`

### `templates/extensions/gateway-api/Definitions/_HTTPHeaderFilter.tpl`

- access：read
- operations：consume `gateway-api.definitions.httpHeaderFilter`、`.normalize`

### `templates/extensions/gateway-api/Definitions/_HTTPRequestMirrorFilter.tpl`

- access：read
- operations：consume `gateway-api.definitions.httpRequestMirrorFilter`、`.normalize`

### `templates/extensions/gateway-api/Definitions/_SessionPersistence.tpl`

- access：read
- operations：consume `gateway-api.definitions.sessionPersistence`、`.normalize`

### `templates/extensions/gateway-api/Definitions/_LocalObjectReference.tpl`

- access：read
- operations：consume `gateway-api.definitions.localObjectReference`、`.normalize`

### `templates/api-resources/Definitions/_ObjectMeta.tpl`

- access：read
- operations：consume `definitions.objectMeta`

## 验证设计

- 在 `/tmp/sd-kube-chart/gateway-api-http-route/` 的最小 application Chart 中装载仓库真实模板与被测模板；仅 values 作为 fixture，不替换任何本次新增模板。
- 最小有效场景：原生顶层输入渲染固定 apiVersion/kind、metadata 与 spec，确认无 status 且空 spec 中断。
- 较完整有效场景：覆盖 parentRefs 对象/简写混写、useDefaultGateways、hostnames、rules 内 matches/headers/queryParams/method、八种过滤器原生对象、redirect/urlRewrite、CORS、externalAuth、backendRefs 对象/简写与 filters、timeouts、retry、sessionPersistence，核对归一化输出及官方字段顺序。
- 简写场景：分别覆盖 parentRefs、path、header/query param、各过滤器简写、CORS 与 externalAuth 列表字符串、forwardBody 整数、backendRef filters 及 timeouts/retry/sessionPersistence。
- 关键失败场景：缺失 metadata/spec、枚举非法、数组超限、元素为空白/空对象/null、filter type 缺失/多配/错配、CORS/ExternalAuth 简写显式中断、HTTPPathModifier 双替换字段、urlRewrite/requestRedirect 格式非法、externalAuth grpc/http 同时非空、Service backendRef 缺端口、简写 `#weight`、禁止的响应头、非法 Duration 与 retry codes。
- 依赖复核：所有既有 Gateway API 与 base 模板使用仓库真实实现，本次新增模板之间按实际 define 调用；验证命令使用 `/opt/homebrew/bin/helm template` 并保存场景证据。
