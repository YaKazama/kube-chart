---
updated_at: "2026-12-27T11:41:19Z"
---

# Traefik CRD 资源模板规格

## Purpose

为 Traefik v3.8 的 10 个 `traefik.io/v1alpha1` CRD 提供原生结构的 Helm 渲染模板，使调用方以 CRD 字段原样构造输入即可输出可直接提交的 Kubernetes 资源清单，并在渲染前完成必填、枚举、int 范围、格式与互斥校验。

## ADDED Requirements

### Requirement: 资源模板集合与输出结构

系统 MUST 提供 10 个资源模板、10 个 Spec 模板与按描述类型名划分的 `Definitions` 模板；资源模板 MUST 只输出 `apiVersion`、`kind`、`metadata`、`spec`。

- 资源与模板名：`traefik.http.ingressRoute`、`traefik.http.middleware`、`traefik.http.serversTransport`、`traefik.http.traefikService`、`traefik.tcp.ingressRouteTCP`、`traefik.tcp.middlewareTCP`、`traefik.tcp.serversTransportTCP`、`traefik.tls.tlsOption`、`traefik.tls.tlsStore`、`traefik.udp.ingressRouteUDP`；每个资源另有同名加 `Spec` 后缀的 Spec 模板。
- `apiVersion` 固定为 `traefik.io/v1alpha1`，`kind` 固定为对应 CRD 的 Kind。
- `metadata` 委托 `definitions.objectMeta` 渲染；`spec` 委托对应 Spec 模板渲染。
- 不输出 `status`、文档分隔符或其他资源；未声明的输入字段静默忽略。

#### Scenario: 渲染最小合法资源

- **WHEN** 以 `name` 与 `routes` 调用 `traefik.http.ingressRoute`
- **THEN** 输出含 `apiVersion: traefik.io/v1alpha1`、`kind: IngressRoute`、`metadata.name` 与 `spec.routes` 的 YAML，且不含 `status`

#### Scenario: 未声明字段被忽略

- **WHEN** 输入包含 CRD 未定义的 `foo` 字段
- **THEN** 渲染成功且输出中不含 `foo`

### Requirement: 必填字段缺失时中断

系统 MUST 在渲染前对 CRD `required` 字段执行必填校验；缺失、`null` 或按规格定义为空时 MUST 失败并给出 `[模板名] 字段路径: 原因` 形式的消息。

- Spec 级必填：IngressRoute、IngressRouteTCP、IngressRouteUDP 的 `routes` 必填；其余 7 个资源无 Spec 级必填字段（`spec` 本身仍必填）。
- 子结构必填：`parentRefs[].name`、`routes[].match`、`routes[].services[].name`、`IngressRouteTCP` 与 `IngressRouteUDP` 的 `routes[].services[].port`、`tls.options.name`、`tls.store.name`、`chain.middlewares[].name`、`errors.service.name`、`tap.request.service.name`、`tap.response.service.name`、`TLSStore.certificates[].secretName`、`defaultCertificate.secretName`、`failover.errors`、`failover.fallback`、`failover.service`、`mirroring.name`、`mirroring.mirrors[].name`、`failover.fallback.name`、`failover.service.name`、`highestRandomWeight.services[].name`、`weighted.services[].name` 及各 `middlewares[].name`。
- 每个资源模板的输出必然含非空 `metadata` 与 `spec`；`spec` 为空时失败。

#### Scenario: 缺少必填顶层字段

- **WHEN** 以不含 `routes` 的输入调用 `traefik.tcp.ingressRouteTCP`
- **THEN** 渲染中断，失败消息包含 `routes` 与必填缺失原因

#### Scenario: 缺少必填嵌套字段

- **WHEN** `IngressRoute.route` 的 `match` 为空字符串
- **THEN** 渲染中断，失败消息指向该 `match` 字段

### Requirement: 枚举字段归一化与非法值中断

系统 MUST 在渲染前将枚举字段大小写不敏感地归一化为 CRD 官方拼写；不在允许集合中的值 MUST 失败并给出合法值范围。

- `routes[].kind` 允许 `Rule`；`routes[].observability.traceVerbosity` 允许 `minimal`、`detailed`；`IngressRouteTCP.routes[].syntax` 允许 `v3`、`v2`；`IngressRoute.routes[].syntax` 在 CRD 中无枚举约束，按普通字符串处理。
- `Service.kind` 允许 `Service`、`TraefikService`；`Service.strategy` 允许 `wrr`、`p2c`、`hrw`、`leasttime`、`RoundRobin`。
- `Cookie.sameSite` 接受 `none`、`lax`、`strict` 及 CRD 同时列出的 `None`、`Lax`、`Strict`（大小写不敏感），输出归一化为小写 `none`、`lax`、`strict`。
- `TLSOption.clientAuth.clientAuthType` 允许 `NoClientCert`、`RequestClientCert`、`RequireAnyClientCert`、`VerifyClientCertIfGiven`、`RequireAndVerifyClientCert`。

#### Scenario: 大小写不敏感归一化

- **WHEN** `TLSOption.clientAuth.clientAuthType` 输入 `requireandverifyclientcert`
- **THEN** 输出为 `RequireAndVerifyClientCert`

#### Scenario: 非法枚举值中断

- **WHEN** `Cookie.sameSite` 输入 `bogus`
- **THEN** 渲染中断，失败消息包含允许值列表

### Requirement: int 范围校验

系统 MUST 在渲染前对带 `minimum`/`maximum` 的整数字段按 CRD 闭区间校验；越界 MUST 失败并给出允许范围，且不做四舍五入或截断。

- 无下界上限：`IngressRoute.routes[].priority` 与 `IngressRouteTCP.routes[].priority` 最大 `9223372036854775000`。
- 下限：`weight`、`depth`、`amount`、`average`、`burst`、`attempts`、`headers.stsSeconds`、`compress.minResponseBodyBytes` 最小 `0`；`circuitBreaker.responseCode` 闭区间 `100-599`；`proxyProtocol.version` 闭区间 `1-2`；`retry.maxRequestBodyBytes`、`tap.request.maxRecordBodySize`、`tap.response.maxRecordBodySize`、`ServersTransport.maxIdleConnsPerHost` 最小 `-1`。
- 未带范围的整数字段 MUST 仍按整数语义接受整数值输入并输出整数，不接受小数。

#### Scenario: 越界中断

- **WHEN** `Middleware.circuitBreaker.responseCode` 输入 `99` 或 `600`
- **THEN** 渲染中断，失败消息包含 `100` 与 `599`

#### Scenario: 边界值通过

- **WHEN** `proxyProtocol.version` 输入 `1` 与 `2`
- **THEN** 两者均渲染为对应整数

### Requirement: base.int.range 单侧边界

系统 MUST 允许 `base.int.range` 三值形式以 `nil` 省略最小值或最大值并只校验另一侧边界；两侧边界均为 `nil`、边界非数值或越界时 MUST 失败并保留 `[base.int.range]` 前缀。

- 省略时只对未省略侧执行闭区间边界比较，返回值与输入数值一致且不转换类型。
- 三值形式不允许同时省略最小值与最大值。

#### Scenario: 省略下限仅校验上界

- **WHEN** 以 `(list 5 nil 10)` 调用 `base.int.range`
- **THEN** 返回 `5`

#### Scenario: 仅上界越界中断

- **WHEN** 以 `(list 5 nil 3)` 调用 `base.int.range`
- **THEN** 渲染中断，失败消息包含上界 `3`

#### Scenario: 两侧边界同时省略

- **WHEN** 以 `(list 5 nil nil)` 调用 `base.int.range`
- **THEN** 渲染中断，失败消息包含至少指定一侧边界的提示

### Requirement: int64 精度保持

系统 MUST 在 Traefik 整数字段渲染结果中保持 int64 范围内输入值的十进制精度；输入类型为 `float64` 时不要求恢复精度。

- 输入为 `int`、`int64` 或十进制整数字符串且值位于 int64 范围时，输出整数值 MUST 与输入值一致，不得因中间转换变为近似值。
- `IngressRoute.routes[].priority` 与 `IngressRouteTCP.routes[].priority` 的整数字符串与原生 int64 输入 MUST 按原值完成范围校验并输出整数。
- 超出 int64 范围的输入仍按对应范围校验失败。

#### Scenario: priority 最大值字符串保持精度

- **WHEN** `IngressRoute.routes[].priority` 输入字符串 `9223372036854775000`
- **THEN** 输出包含 `priority: 9223372036854775000`，不含 `9223372036854774784`

#### Scenario: int64 负值字符串保持精度

- **WHEN** `IngressRouteTCP.routes[].priority` 输入字符串 `-9223372036854775000`
- **THEN** 输出包含 `priority: -9223372036854775000`

### Requirement: 重点字段格式校验

系统 MUST 在渲染前按 CRD `pattern` 校验时长字符串与状态码数组元素；不匹配 MUST 失败。

- 时长字段（`^([0-9]+(ns|us|µs|ms|s|m|h)?)+$`）：`IngressRoute.routes[].respondingTimeouts.readTimeout`/`writeTimeout`、`circuitBreaker.checkPeriod`/`recoveryDuration`、`rateLimit.redis.dialTimeout`/`readTimeout`/`writeTimeout`、`retry.initialInterval`/`timeout`、`tap.request.timeout`、`tap.response.timeout`、`ServersTransport.forwardingTimeouts.dialTimeout`/`idleConnTimeout`/`pingTimeout`/`readIdleTimeout`/`readTimeout`/`responseHeaderTimeout`/`writeTimeout`、`ServersTransportTCP.dialKeepAlive`/`dialTimeout`/`terminationDelay`。
- 状态码数组元素（`^([1-5][0-9]{2}[,-]?)+$`）：`Middleware.errors.status[]`、`Middleware.retry.status[]`。
- 时长字段在 CRD 中为 IntOrString；字符串形态按 pattern 校验，整数形态按整数值接受并保留。状态码数组元素为 string 数组，逐元素校验 pattern 且保留原值。

#### Scenario: 合法时长通过

- **WHEN** `circuitBreaker.checkPeriod` 输入 `1m30s`
- **THEN** 输出保留该时长字符串

#### Scenario: 非法时长中断

- **WHEN** `circuitBreaker.checkPeriod` 输入 `abc`
- **THEN** 渲染中断，失败消息指向该字段

#### Scenario: 状态码数组非法元素中断

- **WHEN** `retry.status` 输入包含 `999`
- **THEN** 渲染中断，失败消息指向 `retry.status`

### Requirement: CEL 与 maxItems 校验

系统 MUST 在渲染前处理 CRD 的 CEL 规则与 `maxItems`；违反 MUST 失败。

- `IngressRoute.routes[].respondingTimeouts`：`readTimeout` 与 `writeTimeout` 至少设置一个；两者均非零时限时 `readTimeout` MUST 不大于 `writeTimeout`（整数值按秒比较）。
- `Middleware.addPrefix.prefix` MUST 以 `/` 开头；校验只判断首字符，不改写原值。
- `ServersTransport.rootCAs[]` 与 `ServersTransportTCP.tls.rootCAs[]` 的每项 MUST 不同时设置 `secret` 与 `configMap`。
- `IngressRoute.routes` 元素数 MUST 不超过 `100000`。

#### Scenario: respondingTimeouts 同时缺失

- **WHEN** `respondingTimeouts` 为空 map
- **THEN** 渲染中断，提示至少设置 `readTimeout` 或 `writeTimeout`

#### Scenario: readTimeout 大于 writeTimeout

- **WHEN** `readTimeout` 为 `10s` 且 `writeTimeout` 为 `5s`
- **THEN** 渲染中断，提示读取超时不得大于写入超时

#### Scenario: RootCA 同时设置两个引用

- **WHEN** `rootCAs` 元素同时含 `secret` 与 `configMap`
- **THEN** 渲染中断，提示二者不可同时设置

### Requirement: 互斥分支恰好选择一个

系统 MUST 对 Middleware、MiddlewareTCP、TraefikService 的 Spec 级互斥组执行恰好单选校验：设置 0 个或同时设置多个分支时 MUST 失败。

- Middleware 互斥组为 27 个分支：`addPrefix`、`basicAuth`、`buffering`、`chain`、`circuitBreaker`、`compress`、`contentType`、`digestAuth`、`encodedCharacters`、`errors`、`forwardAuth`、`grpcWeb`、`headers`、`inFlightReq`、`ipAllowList`、`ipWhiteList`、`passTLSClientCert`、`plugin`、`rateLimit`、`redirectRegex`、`redirectScheme`、`replacePath`、`replacePathRegex`、`retry`、`stripPrefix`、`stripPrefixRegex`、`tap`。
- MiddlewareTCP 互斥组为 3 个分支：`inFlightConn`、`ipAllowList`、`ipWhiteList`。
- TraefikService 互斥组为 4 个分支：`failover`、`highestRandomWeight`、`mirroring`、`weighted`。
- 每个分支由 `Definitions/` 下独立模板渲染；校验只在分支存在性层面执行，分支内部字段仍按各自校验规则处理。

#### Scenario: 缺少全部互斥分支

- **WHEN** `Middleware` 输入的 Spec 中不含上述 27 个分支中任意一个
- **THEN** 渲染中断，提示必须且只能设置一个分支

#### Scenario: 同时设置多个互斥分支

- **WHEN** `TraefikService` 输入同时含 `weighted` 与 `mirroring`
- **THEN** 渲染中断，提示互斥分支冲突

### Requirement: 共享结构与独占结构模板

系统 MUST 提供 78 个结构模板，模板名统为 `traefik.definitions.<能力>` 并放在 `Definitions/`：16 个共享结构模板、34 个 Spec 级互斥分支模板（Middleware 27、MiddlewareTCP 3、TraefikService 4）、9 个族内嵌套独占结构模板、2 个无类型名对象模板与 17 个非族独占结构模板。

- 共享结构（按描述类型名合并且字段形态一致）：MiddlewareRef、Cookie、Sticky、Healthcheck、PassiveHealthCheck、ResponseForwarding、Service、IPStrategy、Domain、Options、Store、ProxyProtocol、SourceCriterion、SAN、RootCA、Spiffe。
- 异名结构不合并：BasicAuth 与 DigestAuth；Certificate 与 DefaultCertificate；IngressRouteRef、MiddlewareRef、ObjectReference、Options 与 Store；Fallback 与 Service。
- 同名不同形态按归属路径前缀命名：`ingressRouteTLS`、`ingressRouteTCPTLS`、`forwardAuthTLS`、`redisTLS`、`serversTransportTCPTLS`、`middlewareIPAllowList`、`middlewareTCPIPAllowList`、`middlewareIPWhiteList`、`middlewareTCPIPWhiteList`。
- 无类型名对象按字段名 lowerCamel 命名：`encodedCharacters`、`ipWhiteList`（作为 Middleware 分支按冲突消歧命名为 `middlewareIPWhiteList`）、`info`、`redis`。
- 共享结构与独占结构模板只输出其结构的 YAML 字段片段，并在各自字段上保留同一必填、枚举、范围与格式校验语义。

#### Scenario: 共享结构复用

- **WHEN** `IngressRoute.routes[].services[].sticky` 与 `TraefikService.weighted.services[].sticky` 输入相同字段
- **THEN** 两者通过同一 `traefik.definitions.sticky` 渲染且结果一致

#### Scenario: 同名不同形模板互不覆盖

- **WHEN** 分别渲染 `IngressRoute.tls` 与 `ServersTransportTCP.tls`
- **THEN** 分别命中 `traefik.definitions.ingressRouteTLS` 与 `traefik.definitions.serversTransportTCPTLS`，互不共享字段

### Requirement: map 字段值类型校验

系统 MUST 对 `additionalProperties` 声明为 string 的 map 字段校验全部值为 string；存在非 string 值时 MUST 失败。`Middleware.plugin` 保留任意结构，不做值类型校验。

- 涉及的 map 字段：`healthCheck.headers`、`errors.statusRewrites`（值为 integer）、`headers.customRequestHeaders`、`headers.customResponseHeaders`、`headers.sslProxyHeaders`。

#### Scenario: map 值类型非法

- **WHEN** `healthCheck.headers` 的值传入整数
- **THEN** 渲染中断，失败消息指向该字段

#### Scenario: plugin 保留任意结构

- **WHEN** `plugin` 输入含任意嵌套结构的 map
- **THEN** 按输入结构原样渲染

### Requirement: 输入形态

系统 MUST 只接受 CRD 原生结构输入（原生标量、数组、map），不提供抽象字符串简写。

- 数组字段接受 YAML 数组；字符串字段接受标量并归一化为字符串。
- 整数字段接受整数、无小数数值与纯整数字符串；小数与其他类型 MUST 失败。
- 布尔字段接受原生 bool 与任意大小写 `true`/`false` 字符串，归一化为小写输出。
- 未列在 CRD 中的字段静默忽略。

#### Scenario: 字符串简写被拒绝

- **WHEN** `services` 字段输入一个字符串而非数组
- **THEN** 渲染中断，提示必须为数组类型

#### Scenario: 布尔字段归一化

- **WHEN** `passHostHeader` 输入 `TRUE`
- **THEN** 输出 `passHostHeader: true`

### Requirement: 失败消息格式

系统 MUST 在自身校验失败时输出 `[模板名] 字段路径: 错误原因` 形式的消息；委托模板失败时保留被委托模板前缀。

#### Scenario: 模板自身校验失败

- **WHEN** `Middleware` 互斥校验失败
- **THEN** 消息以 `[traefik.http.middlewareSpec]` 开头并带字段路径

## 非目标

- 不提供跨资源组合的父 Chart 入口或 Helm Hooks。
- 不创建用户文档与稳定样例。
- 不校验 CRD 之外的业务语义（如引用的资源是否存在、证书内容、路由规则语法正确性）。
- 不输出 `status` 字段。
