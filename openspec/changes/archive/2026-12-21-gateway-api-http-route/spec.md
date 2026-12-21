---
updated_at: "2026-12-21T06:09:21Z"
---

# Gateway API HTTPRoute 规格

## Purpose

为 library Chart 增加 Gateway API v1.7 `HTTPRoute` 的模板渲染能力，支持原生结构与本规格定义的字符串简写，并复用已有 Gateway API 共享定义。

## ADDED Requirements

### Requirement: HTTPRoute 资源与顶层渲染

系统 MUST 渲染固定的 `gateway.networking.k8s.io/v1` `HTTPRoute` 资源；输入使用与 `metadata`、`spec` 字段同层的扁平结构，不读取 `metadata` 或 `spec` 嵌套包装键。

#### Scenario: 渲染资源头、元数据与规格

- **WHEN** 调用 `gateway-api.routing.httpRoute` 且上下文包含有效名称与至少一个规格字段
- **THEN** 输出依次包含固定 `apiVersion: "gateway.networking.k8s.io/v1"`、`kind: "HTTPRoute"`、由 `definitions.objectMeta` 生成的 `metadata` 与由 `gateway-api.routing.httpRouteSpec` 生成的 `spec`

#### Scenario: 缺少规格内容

- **WHEN** 上下文没有可渲染的规格字段，或 `httpRouteSpec` 返回空内容
- **THEN** 渲染中断并报告 `spec` 为空

#### Scenario: 忽略状态

- **WHEN** 输入包含 `status` 字段
- **THEN** 输出不包含 `status`，也不读取其内容

### Requirement: HTTPRouteSpec 父引用、默认网关与主机名

系统 MUST 按官方字段顺序处理 `parentRefs`、`useDefaultGateways`、`hostnames` 与 `rules`。

#### Scenario: parentRefs 归一化与去重

- **WHEN** `parentRefs` 为对象与 `<name>[@namespace][:port][#sectionName][/kind][/group]` 字符串混写的数组
- **THEN** 每项归一化为 `ParentReference` 并按 `gateway-api.definitions.parentReference` 校验；同一父资源（按 `group`、`kind`、`namespace`、`name` 及默认值判定）必须使用相同的 `sectionName`、`port` 字段组合且选择值不重复，重复项折叠

#### Scenario: parentRefs 非法元素或选择冲突

- **WHEN** `parentRefs` 含空白字符串、空对象、`null` 或非对象/字符串元素，或同一父资源的选择字段组合不一致
- **THEN** 渲染中断

#### Scenario: useDefaultGateways 枚举归一化

- **WHEN** `useDefaultGateways` 为大小写不敏感的 `All` 或 `None`
- **THEN** 输出官方拼写；字段缺失时省略，显式空字符串、`null` 或非法枚举中断

#### Scenario: hostnames 校验

- **WHEN** `hostnames` 为字符串数组
- **THEN** 元素去除首尾空白并转小写，须匹配 1～253 字符 Hostname 模式且不得为 IP 地址，重复项折叠；空白字符串、非字符串、`null` 或超限元素中断；空结果省略

### Requirement: HTTPRouteSpec 规则集合

系统 MUST 接受对象数组形式的 `rules`，每项委托 `gateway-api.definitions.httpRouteRule` 渲染。

#### Scenario: rules 元素与名称唯一性

- **WHEN** `rules` 含多个对象元素
- **THEN** 每项按 `HTTPRouteRule` 渲染，规则 `name` 忽略大小写比较且同一路由内不得重复；重复项按归一化结果折叠

#### Scenario: rules 非法输入

- **WHEN** `rules` 非数组，或含字符串、空对象或 `null` 元素
- **THEN** 渲染中断

### Requirement: HTTPRouteRule 字段

系统 MUST 按官方字段顺序处理 `name`、`matches`、`filters`、`backendRefs`、`timeouts`、`retry` 与 `sessionPersistence`。

#### Scenario: 完整规则渲染

- **WHEN** 规则对象包含 `name`、`matches`、`filters`、`backendRefs`、`timeouts`、`retry` 与 `sessionPersistence`
- **THEN** 各字段按各自契约渲染并输出；`name` 去除首尾空白、转小写并校验 1～253 字符 SectionName；缺失或空白字段省略

#### Scenario: 规则集合字段类型约束

- **WHEN** `matches` 含非对象元素，或 `filters`、`backendRefs` 含空白字符串、空对象、`null` 或非法类型元素
- **THEN** 渲染中断

#### Scenario: 规则内对象或简写字段

- **WHEN** `timeouts`、`retry` 或 `sessionPersistence` 为合法对象或字符串简写
- **THEN** 对应简写先归一化为对象，再进入对应结构模板校验与渲染；缺失、`null` 或空白字符串省略

### Requirement: HTTPRouteMatch 与匹配简写

系统 MUST 按官方字段顺序处理 `path`、`headers`、`queryParams` 与 `method`。

#### Scenario: path 对象与简写

- **WHEN** `path` 为 `HTTPPathMatch` 对象或 `[type] [value]` 字符串
- **THEN** 字符串按空格或逗号分词，首段大小写不敏感为 `Exact`、`PathPrefix`、`RegularExpression` 时视为 `type`（最多两级），否则视为 `value`（最多一级）；`type` 归一化为官方枚举，`value` 最长 1024 字符；`Exact`/`PathPrefix`（含未指定 `type` 的默认情况）的 `value` 必须以 `/` 开头且不得包含连续 `/`；空对象或无字段时省略

#### Scenario: path 非法输入

- **WHEN** `path` 字符串段数超限、`type` 非法、`value` 超长或不满足路径约束
- **THEN** 渲染中断

#### Scenario: headers 与 queryParams 对象或简写

- **WHEN** `headers` 或 `queryParams` 数组元素为对象或 `[type] <name=value>` 字符串
- **THEN** 字符串按空格或逗号分词，可选 `type` 为大小写不敏感的 `Exact` 或 `RegularExpression`，`=` 区分 name 与 value；name 为 1～256 字符合法 header 名称；header value 为 1～4096 字符，query value 为 1～1024 字符；对象与简写输出字段均为 `type`、`name`、`value`

#### Scenario: headers 或 queryParams 非法输入

- **WHEN** 字符串缺少 `name=value`、`type` 非法、name/value 为空或超限、或数组元素为空白字符串/空对象/`null`
- **THEN** 渲染中断

#### Scenario: method 枚举归一化

- **WHEN** `method` 为大小写不敏感的 `GET`、`HEAD`、`POST`、`PUT`、`DELETE`、`CONNECT`、`OPTIONS`、`TRACE` 或 `PATCH`
- **THEN** 输出官方大写拼写；缺失或空白省略，其他值或非字符串中断

### Requirement: HTTPRouteFilter 原生对象与类型互斥

系统 MUST 接受 `type` 为 `RequestHeaderModifier`、`ResponseHeaderModifier`、`RequestMirror`、`RequestRedirect`、`URLRewrite`、`CORS`、`ExternalAuth` 或 `ExtensionRef` 的过滤器对象，输入大小写不敏感并归一化为官方拼写。

#### Scenario: 过滤器配置唯一匹配

- **WHEN** 过滤器对象的八个配置字段 `requestHeaderModifier`、`responseHeaderModifier`、`requestMirror`、`requestRedirect`、`urlRewrite`、`cors`、`externalAuth`、`extensionRef` 中恰有一个具有非空渲染内容且其类型与 `type` 对应
- **THEN** 输出 `type` 与该配置字段，并按官方字段顺序委托对应结构模板

#### Scenario: 过滤器配置缺失、重复或类型不匹配

- **WHEN** 八个配置字段均无有效内容、存在多个非空配置字段，或唯一非空配置字段与 `type` 不匹配
- **THEN** 渲染中断

#### Scenario: 配置字段委托边界

- **WHEN** 配置字段类型合法
- **THEN** `requestHeaderModifier`、`responseHeaderModifier` 委托 `gateway-api.definitions.httpHeaderFilter`，`requestMirror` 委托 `gateway-api.definitions.httpRequestMirrorFilter`，`requestRedirect` 委托 `gateway-api.definitions.httpRequestRedirectFilter`，`urlRewrite` 委托 `gateway-api.definitions.httpURLRewriteFilter`，`cors` 委托 `gateway-api.definitions.httpCORSFilter`，`externalAuth` 委托 `gateway-api.definitions.httpExternalAuthFilter`，`extensionRef` 委托 `gateway-api.definitions.localObjectReference`

### Requirement: HTTPRouteFilter 字符串简写

系统 MUST 接受 `<type> -> <配置>` 形式的过滤器字符串简写；`->` 两侧允许空白，`type` 大小写不敏感且必须与箭头后的配置类型对应。

#### Scenario: header modifier 简写

- **WHEN** 简写类型为 `RequestHeaderModifier` 或 `ResponseHeaderModifier`，箭头后为 `set|add|remove (<entries>)`
- **THEN** 动作关键字大小写不敏感，括号内条目以空白分隔且至少一项；`set`/`add` 条目为 `<name=value>`，`remove` 条目为名称或 `[name]`；结果交由 `gateway-api.definitions.httpHeaderFilter` 校验

#### Scenario: requestMirror 简写

- **WHEN** 简写类型为 `RequestMirror`
- **THEN** 箭头后接受 `<name>[@namespace][:port][/kind][/group][#percent]|[#<numerator>[/denominator]]` 并委托既有 mirror 归一化

#### Scenario: extensionRef 简写

- **WHEN** 简写类型为 `ExtensionRef`
- **THEN** 箭头后接受 `<group>/<kind>/<name>`（允许空 `group`）并委托既有 LocalObjectReference 归一化

#### Scenario: requestRedirect 与 urlRewrite 简写

- **WHEN** 简写类型为 `RequestRedirect` 或 `URLRewrite`
- **THEN** 箭头后按对应简写格式解析并委托对应结构模板渲染

#### Scenario: CORS 与 ExternalAuth 简写报错

- **WHEN** 简写类型为 `CORS` 或 `ExternalAuth`
- **THEN** 显式中断报错，提示该过滤器类型不支持字符串简写

#### Scenario: 非法过滤器简写

- **WHEN** 简写缺失 `->`、箭头后为空、类型未知或配置格式非法
- **THEN** 渲染中断

### Requirement: HTTPRequestRedirectFilter 与 HTTPURLRewriteFilter

系统 MUST 按官方字段顺序校验并渲染两个改写过滤器。

#### Scenario: requestRedirect 对象

- **WHEN** `requestRedirect` 为对象
- **THEN** 按顺序处理 `scheme`、`hostname`、`path`、`port`、`statusCode`；`scheme` 只接受 `http`、`https`；`hostname` 为 1～253 字符 PreciseHostname 并转小写；`path` 委托 `gateway-api.definitions.httpPathModifier`；`port` 为 1～65535；`statusCode` 为 `301`、`302`、`303`、`307` 或 `308` 的整数枚举；缺失或空白省略，非法值中断

#### Scenario: requestRedirect 简写

- **WHEN** 字符串为 `[scheme:][hostname][@<path type>[<value>]][:port][#statusCode]`
- **THEN** 可选段依次归一化为 `scheme`、`hostname`、`path`、`port`、`statusCode`；路径段由 `gateway-api.definitions.httpPathModifier.normalize` 解析；非法段、越界端口或非法状态码中断

#### Scenario: urlRewrite 对象与简写

- **WHEN** `urlRewrite` 为对象或 `[hostname][@<path type>[<value>]]` 字符串
- **THEN** 按 `hostname`、`path` 顺序处理并复用同一 PreciseHostname 与 HTTPPathModifier 校验；空内容或非法值中断

### Requirement: HTTPPathModifier 与路径简写

系统 MUST 校验 `HTTPPathModifier` 的 `type`、`replaceFullPath` 与 `replacePrefixMatch`。

#### Scenario: path modifier 对象互斥

- **WHEN** `path` 对象包含 `type` 及至多一个非空的 `replaceFullPath` 或 `replacePrefixMatch`
- **THEN** `type` 为大小写不敏感的 `ReplaceFullPath` 或 `ReplacePrefixMatch` 并输出官方拼写；两个替换值均为可选且去除首尾空白后最长 1024 字符；两者同时非空时中断；原生对象不强制 `type` 与具体替换字段对应；输出顺序为 `type`、`replaceFullPath`、`replacePrefixMatch`

#### Scenario: path modifier 简写

- **WHEN** `requestRedirect` 或 `urlRewrite` 简写包含 `@<type>[<value>]`
- **THEN** `type` 大小写不敏感归一化为官方枚举，非空 `<value>` 写入对应替换字段，空 `<value>` 不写入替换字段；格式或枚举非法时中断

### Requirement: HTTPCORSFilter

系统 MUST 按官方字段顺序处理 `allowOrigins`、`allowCredentials`、`allowMethods`、`allowHeaders`、`exposeHeaders` 与 `maxAge`。

#### Scenario: CORS 列表字段对象与简写

- **WHEN** `allowOrigins`、`allowMethods`、`allowHeaders` 或 `exposeHeaders` 为字符串数组或空格/逗号分隔的字符串
- **THEN** 字符串拆分后去除首尾空白并丢弃空段，数组元素必须为非空字符串；归一化后去重并应用数量上限；空白或空结果省略，非法元素或类型中断

#### Scenario: CORS 字段校验

- **WHEN** 各字段提供值
- **THEN** `allowOrigins` 每项 1～253 字符且匹配 CORSOrigin 模式；`allowMethods` 只接受大小写不敏感的 `GET`、`HEAD`、`POST`、`PUT`、`DELETE`、`CONNECT`、`OPTIONS`、`TRACE`、`PATCH`、`*` 并归一化为官方拼写；`allowHeaders` 与 `exposeHeaders` 每项为 1～256 字符合法 header 名称；`allowCredentials` 接受原生 bool 或大小写不敏感 `true`/`false` 字符串并归一化为小写，显式 `false` 必须输出，缺失或空白省略；`maxAge` 为不小于 1 的整数，缺失或空白省略

#### Scenario: CORS 非法输入

- **WHEN** `allowCredentials` 非 boolean、`maxAge` 非整数或小于 1、`allowOrigins` 超长或不匹配模式、`allowMethods` 非法枚举或 header 名称非法
- **THEN** 渲染中断

### Requirement: HTTPExternalAuthFilter

系统 MUST 按官方字段顺序处理 `protocol`、`backendRef`、`grpc`、`http` 与 `forwardBody`。

#### Scenario: protocol 与 backendRef

- **WHEN** `externalAuth` 对象包含必填 `protocol` 与 `backendRef`
- **THEN** `protocol` 只接受大小写不敏感的 `HTTP`、`GRPC` 并输出官方拼写；`backendRef` 接受 BackendObjectReference 对象或 `<name>[@namespace][:port][/kind][/group]` 简写，核心组 Service 必须指定端口，简写不接受 `#weight`；缺失、空值或非法值中断

#### Scenario: grpc 与 http 互斥及配置

- **WHEN** `grpc` 或 `http` 提供非空配置
- **THEN** `grpc` 接受对象或空格/逗号分隔字符串（归一化为 `allowedHeaders`），`http` 接受对象；`grpc.allowedHeaders`、`http.allowedHeaders`、`http.allowedResponseHeaders` 支持数组或空格/逗号分隔字符串；`http.path` 去除首尾空白后最长 1024 字符并匹配路径字符集；`allowedResponseHeaders` 大小写不敏感拒绝 `Content-Length`、`Transfer-Encoding`、`TE`、`Connection`、`Keep-Alive`、`Upgrade`、`Proxy-Connection`、`Trailer`、`HTTP2-Settings`、`Expect`、`Host`、`Authority`、`:authority`、`Proxy-Authenticate`、`Proxy-Authorization`；`grpc` 与 `http` 同为非空时中断

#### Scenario: forwardBody

- **WHEN** `forwardBody` 为对象或抽象整数
- **THEN** 归一化为包含 `maxSize` 的 `ForwardBodyConfig`；`maxSize` 接受不小于 0 的整数且显式 `0` 必须输出；空对象、`null` 或空白省略；非法类型或负数中断

### Requirement: HTTPBackendRef 与后端简写

系统 MUST 按官方字段顺序处理 `group`、`kind`、`name`、`namespace`、`port`、`weight` 与 `filters`。

#### Scenario: HTTPBackendRef 对象

- **WHEN** `backendRefs` 元素为对象
- **THEN** 基础引用字段委托 `gateway-api.definitions.backendRef` 校验并渲染，核心组 Service 必须指定 1～65535 端口，`weight` 为 0～1000000 且显式 `0` 保留；`filters` 最多 16 项并委托 `gateway-api.definitions.httpRouteFilter`

#### Scenario: HTTPBackendRef 简写

- **WHEN** 元素为 `<name>[@namespace][:port][#weight][/kind][/group][ filters (<filter>, ...)]` 字符串
- **THEN** 基础引用委托 `gateway-api.definitions.backendRef.normalize`；`filters` 关键字大小写不敏感，括号内至少一组、组间以逗号分隔且最多 4 组，每组委托 `gateway-api.definitions.httpRouteFilter.normalize`；空组、超限或非法格式中断

#### Scenario: backendRefs 非法输入

- **WHEN** `backendRefs` 元素为空白字符串、空对象、`null` 或非法类型
- **THEN** 渲染中断

### Requirement: HTTPRouteTimeouts 与 HTTPRouteRetry

系统 MUST 按官方字段顺序校验并渲染 `timeouts` 与 `retry`。

#### Scenario: timeouts 对象与简写

- **WHEN** `timeouts` 为对象或 `[request] [backendRequest]` 字符串
- **THEN** 字符串按空格或逗号拆分为最多两段，依次映射 `request`、`backendRequest`；每个值须匹配 Gateway API Duration 模式 `^([0-9]{1,5}(h|m|s|ms)){1,4}$`；缺失或空白省略，超段或格式非法中断

#### Scenario: retry 对象

- **WHEN** `retry` 为对象
- **THEN** 按 `codes`、`attempts`、`backoff` 顺序渲染；`codes` 为 400～599 的整数数组；`attempts` 为不小于 0 的整数且显式 `0` 保留；`backoff` 匹配 Duration 模式；缺失或空白字段省略

#### Scenario: retry 简写

- **WHEN** `retry` 为 `[attempts] [backoff] codes (codes, ...)` 字符串
- **THEN** `codes` 关键字大小写不敏感，括号内代码按空格或逗号分隔且须至少一个 400～599 的整数；`codes` 前的可选段按空格或逗号分隔，纯整数映射 `attempts`，Duration 映射 `backoff`，同时存在两段时顺序为 `attempts`、`backoff`；空段、非法值或缺少 `codes (...)` 中断

### Requirement: SessionPersistence 与共享定义复用

系统 MUST 复用已有 Gateway API 共享定义，不重复实现其校验逻辑。

#### Scenario: sessionPersistence 对象与简写

- **WHEN** `rules[].sessionPersistence` 为对象或 `Cookie -> [lifetime][:name][:path][#absoluteTimeout]`、`Header -> <name>[#absoluteTimeout]` 字符串
- **THEN** 委托 `gateway-api.definitions.sessionPersistence.normalize` 与 `gateway-api.definitions.sessionPersistence` 完成归一化、校验与渲染；缺失、`null`、空白字符串或归一化后无字段时省略

#### Scenario: 共享定义边界

- **WHEN** 使用 `ParentReference`、`BackendRef`、`HTTPHeaderFilter`、`HTTPRequestMirrorFilter`、`SessionPersistence`、`LocalObjectReference` 或 `ObjectMeta`
- **THEN** 复用对应既有模板的字段校验、归一化、输出与失败边界，不复制其逻辑

### Requirement: 集合归一化与数量上限

系统 MUST 在归一化后对集合元素去重并检查官方数量上限；可选集合缺失、`null`、显式空集合或清洗后为空时省略输出。

#### Scenario: 数量上限

- **WHEN** 集合字段在归一化去重后的元素数量为：`parentRefs` 超过 32、`hostnames` 超过 16、`rules` 超过 16、`matches` 超过 64、`headers` 超过 16、`queryParams` 超过 16、`filters` 超过 16、`backendRefs` 超过 16、`cors.allowOrigins` 超过 64、`cors.allowMethods` 超过 9、`cors.allowHeaders` 超过 64、`cors.exposeHeaders` 超过 64、`externalAuth.grpc.allowedHeaders` 超过 64、`externalAuth.http.allowedHeaders` 超过 64、`externalAuth.http.allowedResponseHeaders` 超过 64，或后端简写 `filters (...)` 超过 4 组
- **THEN** 渲染中断

#### Scenario: 重复项与空集合

- **WHEN** 可选集合包含归一化后相同的重复项
- **THEN** 重复项折叠且不影响上限计数；清洗后为空时不输出该字段

### Requirement: 字段顺序与失败中断

系统 MUST 按官方 API 字段表顺序处理并渲染各结构字段；任何校验失败必须中断渲染，不得输出部分结果。

#### Scenario: 顶层输出顺序

- **WHEN** 资源渲染成功
- **THEN** 顶层字段顺序固定为 `apiVersion`、`kind`、`metadata`、`spec`，且不输出 `status`

#### Scenario: 校验失败

- **WHEN** 必填缺失、类型非法、枚举非法、互斥冲突、数量超限或字符串简写格式非法
- **THEN** Helm 渲染以持有该字段或简写解析的模板前缀报错并中断，不生成半成品资源

## 非目标

- 不渲染或处理 `status`。
- 不实现 Gateway API 的其他资源类型。
