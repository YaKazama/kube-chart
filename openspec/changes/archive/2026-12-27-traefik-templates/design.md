# Traefik CRD 资源模板设计

## 技术目标

- capability：`extensions/traefik`
- artifact-type：Helm library Chart 命名模板
- target：`templates/extensions/traefik/`

## 设计决策

### Decision: 目录与模板命名

- requirements：`资源模板集合与输出结构`、`共享结构与独占结构模板`
- choice：资源与 Spec 模板放 `templates/extensions/traefik/{HTTP,TCP,TLS,UDP}/`，文件 `_<Kind>.tpl` 与 `_<Kind>Spec.tpl`，模板名 `traefik.<小写分组>.<lowerCamel>` 与加 `Spec` 后缀；78 个结构模板放 `Definitions/`，模板名 `traefik.definitions.<能力>`，9 个冲突名取草稿锁定名。
- rationale：draft 已锁定分组目录、模板名规则与 9 个冲突消歧名称。

### Decision: metadata 与 spec 扁平输入

- requirements：`资源模板集合与输出结构`、`必填字段缺失时中断`
- choice：上下文 map 中 ObjectMeta 字段（`name`/`namespace`/`labels`/`annotations`）与 Spec 字段同层；资源模板委托 `definitions.objectMeta` 与对应 Spec 模板，两者输出均须为非空 map。
- rationale：draft 将组织方式交由设计确定；仓库既有资源模板均采用扁平输入。

### Decision: 固定资源身份

- requirements：`资源模板集合与输出结构`
- choice：资源模板先输出 `apiVersion: traefik.io/v1alpha1` 与 `kind: <Kind>`，设置 `_kind`、`_rkind` 为 Kind 并 `unset _pkind`；不输出 `status` 与 `---`。
- rationale：`definitions.objectMeta` 依 `_kind`/`_rkind` 判定 Namespaced 路径；草稿约束不输出 status。

### Decision: Spec 非空与 routes 必填

- requirements：`必填字段缺失时中断`
- choice：10 个资源模板要求 Spec 模板输出非空 map，空时中断；IngressRoute、IngressRouteTCP、IngressRouteUDP 对 `routes` 使用 `base.get` 必填模式。
- rationale：10 个 CRD 顶层 required 均含 `spec`；三者 Spec 级 required 仅有 `routes`。

### Decision: 互斥分支单选

- requirements：`互斥分支恰好选择一个`
- choice：`traefik.http.middlewareSpec`、`traefik.tcp.middlewareTCPSpec`、`traefik.http.traefikServiceSpec` 统计 27/3/4 个分支键的非空数量，非恰好 1 个即中断；每个分支委托独立 Definitions 模板渲染。
- rationale：draft 第 20 行锁定 exactOne；分支模板独立后由 Spec 模板汇总判定存在性。

### Decision: 共享与独占模板划分

- requirements：`共享结构与独占结构模板`
- choice：16 个同名同形结构合并共享模板，34 个 Spec 级互斥分支、9 个族内嵌套、2 个无类型名对象与 17 个非族独占结构各建独立模板；异名同形不合并；9 个同名不同形模板按草稿前缀名区分。
- rationale：draft 第 25 至 28 行已锁定合并集合、排除项与冲突消歧名称。

### Decision: 枚举归一化

- requirements：`枚举字段归一化与非法值中断`
- choice：枚举字段经 `base.string.normalize` 后交 `base.string.enum` 归一化，再交 `base.field` 同值列表校验渲染；`Cookie.sameSite` 接受 CRD 六种拼写，允许列表与输出统一为小写 `none`/`lax`/`strict`，其余枚举使用 CRD 枚举拼写。
- rationale：规则要求渲染前归一化为官方拼写并交 `base.field` 校验；CRD sameSite 同时列出大小写六值。

### Decision: 整数归一化与范围

- requirements：`int 范围校验`、`输入形态`、`base.int.range 单侧边界`
- choice：整数字段经 `base.scalar` 解码后交 `base.signedInt` 归一化，按 CRD `minimum`/`maximum` 调用 `base.int.range`（`priority` 以 `nil` 省略下限仅传上界），最终以 `base.field` 加 `base.int` 输出。
- rationale：`base.scalar.int` 对有符号字符串中断，无法覆盖 `minimum: -1` 字段的纯整数字符串输入；`base.signedInt` 接受负值与 int64 边界。

### Decision: IntOrString 字段分型

- requirements：`重点字段格式校验`、`输入形态`
- choice：IntOrString 字段经 `base.scalar` 解码：整数形态输出整数并跳过 pattern；字符串形态对带 `pattern` 字段按本决策的常量校验后输出文本，无 `pattern` 字段原样输出。
- rationale：CRD 仅对 21 个时长字段声明 pattern；保留原生 IntOrString 形态，不新增数值语义。

### Decision: 格式正则常量

- requirements：`重点字段格式校验`
- choice：`templates/base/_env.tpl` 新增 `TRAEFIK` 子树：`DURATION`（时长 pattern）、`DURATION_PART`（时长分段 pattern）、`STATUS`（状态码数组元素 pattern）；业务模板通过 `base.env` 恢复后读取。
- rationale：规则要求正则常量集中 base.env；分段常量供 CEL 时长比较解析使用。

### Decision: respondingTimeouts CEL

- requirements：`CEL 与 maxItems 校验`
- choice：`traefik.definitions.respondingTimeouts` 要求 `readTimeout`/`writeTimeout` 至少一个非空；两者均非零时用 `TRAEFIK.DURATION_PART` 分段求和为纳秒比较，读取超时大于写入超时即中断；纯整数按秒换算。
- rationale：对应 CRD 两条 CEL；Helm `duration` 只解析整数秒，不能比较 `1h30m` 等复合时长。

### Decision: 其余 CEL 与 maxItems

- requirements：`CEL 与 maxItems 校验`
- choice：`traefik.definitions.addPrefix` 用 `hasPrefix "/"` 校验前缀；`traefik.definitions.rootCA` 要求 `secret` 与 `configMap` 不同时设置；`traefik.http.ingressRouteSpec` 在 `routes` 超过 100000 项时中断。
- rationale：其余 CEL 与 maxItems 均为位置固定的单条存在性或长度判断，无需解析。

### Decision: map 字段处理

- requirements：`map 字段值类型校验`
- choice：`healthCheck.headers`、`errors.statusRewrites`、`headers.customRequestHeaders`/`customResponseHeaders`/`sslProxyHeaders` 先校验全部键与值类型（string 或 integer）再以 `base.map` 渲染；`plugin` 不校验字段直接以 `base.map` 输出。
- rationale：CRD 仅 `plugin` 声明 preserve-unknown-fields，其余 map 声明 additionalProperties 类型。

### Decision: 输入形态与类型门禁

- requirements：`输入形态`
- choice：数组字段由 `base.get` 结果直接 `fromYamlArray` 并以 `base.isFromYamlArrayError` 拒绝非数组；布尔字段经 `base.scalar.bool` 归一化，按结果非空输出；字符串字段经 `base.string.normalize` 归一化；int 与 IntOrString 分别按整数与 IntOrString 决策处理。
- rationale：规则要求集合直接解析、boolean 按归一化结果输出；用户确认不提供抽象字符串简写。

### Decision: 未知字段与 status 忽略

- requirements：`资源模板集合与输出结构`、`输入形态`
- choice：各模板只读取 CRD 已声明字段，其余键不读取、不校验、不输出；不实现 `status` 相关逻辑。
- rationale：规则规定未定义输入字段静默忽略且不输出 status。

### Decision: 失败消息

- requirements：`失败消息格式`
- choice：每个模板失败消息以自身模板名为前缀 `[模板名] 字段路径: 原因`；子模板失败原样透传，调用方仅在 YAML 恢复或空输出保护处使用自身前缀。
- rationale：规则统一失败消息格式为 `[模板名] 字段路径: 错误原因`。

## 依赖契约

### Dependency: `base.env`

- availability：`existing`
- source：`templates/base/_env.tpl`
- operation：`update`
- input：占位值（不读取内容）
- output：可由 `fromYaml` 解析的常量 Map；新增 `TRAEFIK` 子树（`DURATION`、`DURATION_PART`、`STATUS`）
- ownership：`base.env` 只声明静态常量；本次写入限定为新增 `TRAEFIK` 子树，不修改既有键；Traefik 模板只读消费。

### Dependency: `base.int.range`

- availability：`existing`
- source：`templates/base/_validate.tpl`
- operation：`update`
- input：list [数值, 最小值, 最大值]；三值形式中最小值或最大值可为 `nil` 表示省略该侧边界
- output：校验通过的数值原样返回；越界、边界非数值或两侧均为 `nil` 时以 `[base.int.range]` 前缀中断
- ownership：`base.int.range` 负责数值区间判定与 `nil` 单侧边界语义；Traefik 模板负责传入 CRD 边界并对 `priority` 越界给出本模板前缀消息，其余字段沿用其失败前缀。

既有能力引用（`existing` + `consume`）：以下依赖按核心能力与模板规则的既有契约只读复用，本次差异如下。

### Dependency: `base.get`

- availability：`existing`
- source：`templates/base/_get.tpl`
- operation：`consume`
- 本次差异：必填字段传 `required=true`；整数字段与 IntOrString 字段先取原始 YAML 文本再交 `base.scalar`，其余标量字段直接归一化。

### Dependency: `base.field`

- availability：`existing`
- source：`templates/base/_field.tpl`
- operation：`consume`
- 本次差异：仅接收已归一化值与生效判断；枚举传入与 `base.string.enum` 相同的允许列表。

### Dependency: `base.map`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- 本次差异：用于 `plugin`、headers 与 `statusRewrites` 等 map 字段及资源模板 `metadata`/`spec` 输出。

### Dependency: `base.slice`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- 本次差异：用于 status、middlewares、services、routes 等已归一化数组输出。

### Dependency: `base.string`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- 本次差异：渲染普通字符串与枚举字段。

### Dependency: `base.int`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- 本次差异：用于已由 `base.signedInt` 归一化的整数字段输出。

### Dependency: `base.signedInt`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- 本次差异：对所有整数字段归一化，接受负数与带符号整数字符串并校验 int64 边界。

### Dependency: `base.bool`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- 本次差异：渲染已由 `base.scalar.bool` 归一化的布尔字段。

### Dependency: `base.scalar`

- availability：`existing`
- source：`templates/base/_scalar.tpl`
- operation：`consume`
- 本次差异：整数与 IntOrString 字段按 `kind`/`value` 分支。

### Dependency: `base.scalar.bool`

- availability：`existing`
- source：`templates/base/_scalar.tpl`
- operation：`consume`
- 本次差异：布尔字段归一化为 `true`/`false` 或空字符串。

### Dependency: `base.string.normalize`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- 本次差异：字符串字段按 YAML 标量语义归一化。

### Dependency: `base.string.enum`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- 本次差异：按允许列表大小写不敏感归一化枚举值。

### Dependency: `base.isFromYamlError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- 本次差异：保护 `fromYaml` 恢复结果。

### Dependency: `base.isFromYamlArrayError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- 本次差异：保护 `fromYamlArray` 恢复结果。

### Dependency: `base.name`

- availability：`existing`
- source：`templates/base/_k8s.tpl`
- operation：`consume`
- 本次差异：由 `definitions.objectMeta` 间接使用。

### Dependency: `base.namespace`

- availability：`existing`
- source：`templates/base/_k8s.tpl`
- operation：`consume`
- 本次差异：由 `definitions.objectMeta` 间接使用。

### Dependency: `definitions.objectMeta`

- availability：`existing`
- source：`templates/api-resources/Definitions/_ObjectMeta.tpl`
- operation：`consume`
- 本次差异：10 个资源均为 Namespaced，`metadata` 整体委托该模板并校验非空输出。

新增模板（`unavailable` + `add`）：全部 78 个 Definitions 模板与 20 个资源/Spec 模板。

### Dependency: `traefik.definitions.cookie`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`Cookie` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.sticky`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`Sticky` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.healthCheck`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`Healthcheck` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.passiveHealthCheck`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`PassiveHealthCheck` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.responseForwarding`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`ResponseForwarding` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.ipStrategy`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`IPStrategy` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.sourceCriterion`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`SourceCriterion` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.middlewareRef`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`MiddlewareRef` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.domain`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`Domain` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.options`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`Options` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.store`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`Store` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.proxyProtocol`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`ProxyProtocol` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.san`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`SAN` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.rootCA`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`RootCA` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.spiffe`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`Spiffe` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.service`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`Service` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.forwardAuthTLS`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`Middleware.forwardAuth.tls` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.redisTLS`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`Middleware.rateLimit.redis.tls` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.issuer`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`Middleware.passTLSClientCert.info.issuer` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.subject`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`Middleware.passTLSClientCert.info.subject` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.request`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`Middleware.tap.request` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.response`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`Middleware.tap.response` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.errors`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`TraefikService.failover.errors` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.fallback`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`TraefikService.failover.fallback` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.mirrorService`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`TraefikService.mirroring.mirrors[]` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.info`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`Middleware.passTLSClientCert.info` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.redis`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`Middleware.rateLimit.redis` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.addPrefix`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`Middleware.addPrefix` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.basicAuth`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`Middleware.basicAuth` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.buffering`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`Middleware.buffering` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.chain`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`Middleware.chain` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.circuitBreaker`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`Middleware.circuitBreaker` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.compress`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`Middleware.compress` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.contentType`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`Middleware.contentType` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.digestAuth`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`Middleware.digestAuth` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.encodedCharacters`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`Middleware.encodedCharacters` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.errorPage`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`Middleware.errors` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.forwardAuth`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`Middleware.forwardAuth` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.grpcWeb`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`Middleware.grpcWeb` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.headers`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`Middleware.headers` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.inFlightReq`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`Middleware.inFlightReq` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.middlewareIPAllowList`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`Middleware.ipAllowList` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.middlewareIPWhiteList`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`Middleware.ipWhiteList` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.passTLSClientCert`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`Middleware.passTLSClientCert` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.plugin`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`Middleware.plugin` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.rateLimit`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`Middleware.rateLimit` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.redirectRegex`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`Middleware.redirectRegex` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.redirectScheme`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`Middleware.redirectScheme` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.replacePath`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`Middleware.replacePath` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.replacePathRegex`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`Middleware.replacePathRegex` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.retry`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`Middleware.retry` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.stripPrefix`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`Middleware.stripPrefix` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.stripPrefixRegex`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`Middleware.stripPrefixRegex` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.tap`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`Middleware.tap` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.inFlightConn`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`MiddlewareTCP.inFlightConn` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.middlewareTCPIPAllowList`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`MiddlewareTCP.ipAllowList` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.middlewareTCPIPWhiteList`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`MiddlewareTCP.ipWhiteList` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.highestRandomWeight`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`TraefikService.highestRandomWeight` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.weighted`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`TraefikService.weighted` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.mirroring`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`TraefikService.mirroring` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.failover`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`TraefikService.failover` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.ingressRouteRef`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`IngressRoute.parentRefs[]` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.objectReference`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`IngressRouteTCP.routes[].middlewares[]` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.observability`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`IngressRoute.routes[].observability` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.respondingTimeouts`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`IngressRoute.routes[].respondingTimeouts` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.serviceUDP`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`IngressRouteUDP.routes[].services[]` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.serviceTCP`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`IngressRouteTCP.routes[].services[]` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.routeTCP`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`IngressRouteTCP.routes[]` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.routeUDP`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`IngressRouteUDP.routes[]` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.ingressRouteTCPTLS`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`IngressRouteTCP.tls` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.forwardingTimeouts`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`ServersTransport.forwardingTimeouts` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.serversTransportTCPTLS`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`ServersTransportTCP.tls` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.clientAuth`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`TLSOption.clientAuth` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.certificate`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`TLSStore.certificates[]` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.defaultCertificate`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`TLSStore.defaultCertificate` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.defaultGeneratedCert`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`TLSStore.defaultGeneratedCert` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.route`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`IngressRoute.routes[]` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.definitions.ingressRouteTLS`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`IngressRoute.tls` 结构字段上下文 map（字段与 CRD schema 一致）
- output：该结构 YAML map 文本；无有效字段时为空；校验失败中断
- ownership：本层负责本结构字段取值、归一化、校验与渲染；不输出外层键，不处理外层互斥

### Dependency: `traefik.http.ingressRouteSpec`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`IngressRouteSpec` 字段上下文 map
- output：`IngressRouteSpec` YAML map 文本；必填缺失、互斥或校验失败中断
- ownership：本层负责 Spec 级取值、互斥判定与渲染；嵌套结构委托 Definitions 模板，不固定资源身份。

### Dependency: `traefik.http.ingressRoute`

- availability：`unavailable`
- source：无
- operation：`add`
- input：ObjectMeta 字段与 `IngressRouteSpec` 字段同层扁平上下文 map
- output：`apiVersion`/`kind`/`metadata`/`spec` 的 `IngressRoute` YAML 文本；metadata 或 spec 缺失或为空时中断
- ownership：本层固定资源身份并委托 `definitions.objectMeta` 与 `traefik.http.ingressRouteSpec`；不输出 status。

### Dependency: `traefik.http.middlewareSpec`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`MiddlewareSpec` 字段上下文 map
- output：`MiddlewareSpec` YAML map 文本；必填缺失、互斥或校验失败中断
- ownership：本层负责 Spec 级取值、互斥判定与渲染；嵌套结构委托 Definitions 模板，不固定资源身份。

### Dependency: `traefik.http.middleware`

- availability：`unavailable`
- source：无
- operation：`add`
- input：ObjectMeta 字段与 `MiddlewareSpec` 字段同层扁平上下文 map
- output：`apiVersion`/`kind`/`metadata`/`spec` 的 `Middleware` YAML 文本；metadata 或 spec 缺失或为空时中断
- ownership：本层固定资源身份并委托 `definitions.objectMeta` 与 `traefik.http.middlewareSpec`；不输出 status。

### Dependency: `traefik.http.serversTransportSpec`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`ServersTransportSpec` 字段上下文 map
- output：`ServersTransportSpec` YAML map 文本；必填缺失、互斥或校验失败中断
- ownership：本层负责 Spec 级取值、互斥判定与渲染；嵌套结构委托 Definitions 模板，不固定资源身份。

### Dependency: `traefik.http.serversTransport`

- availability：`unavailable`
- source：无
- operation：`add`
- input：ObjectMeta 字段与 `ServersTransportSpec` 字段同层扁平上下文 map
- output：`apiVersion`/`kind`/`metadata`/`spec` 的 `ServersTransport` YAML 文本；metadata 或 spec 缺失或为空时中断
- ownership：本层固定资源身份并委托 `definitions.objectMeta` 与 `traefik.http.serversTransportSpec`；不输出 status。

### Dependency: `traefik.http.traefikServiceSpec`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`TraefikServiceSpec` 字段上下文 map
- output：`TraefikServiceSpec` YAML map 文本；必填缺失、互斥或校验失败中断
- ownership：本层负责 Spec 级取值、互斥判定与渲染；嵌套结构委托 Definitions 模板，不固定资源身份。

### Dependency: `traefik.http.traefikService`

- availability：`unavailable`
- source：无
- operation：`add`
- input：ObjectMeta 字段与 `TraefikServiceSpec` 字段同层扁平上下文 map
- output：`apiVersion`/`kind`/`metadata`/`spec` 的 `TraefikService` YAML 文本；metadata 或 spec 缺失或为空时中断
- ownership：本层固定资源身份并委托 `definitions.objectMeta` 与 `traefik.http.traefikServiceSpec`；不输出 status。

### Dependency: `traefik.tcp.ingressRouteTCPSpec`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`IngressRouteTCPSpec` 字段上下文 map
- output：`IngressRouteTCPSpec` YAML map 文本；必填缺失、互斥或校验失败中断
- ownership：本层负责 Spec 级取值、互斥判定与渲染；嵌套结构委托 Definitions 模板，不固定资源身份。

### Dependency: `traefik.tcp.ingressRouteTCP`

- availability：`unavailable`
- source：无
- operation：`add`
- input：ObjectMeta 字段与 `IngressRouteTCPSpec` 字段同层扁平上下文 map
- output：`apiVersion`/`kind`/`metadata`/`spec` 的 `IngressRouteTCP` YAML 文本；metadata 或 spec 缺失或为空时中断
- ownership：本层固定资源身份并委托 `definitions.objectMeta` 与 `traefik.tcp.ingressRouteTCPSpec`；不输出 status。

### Dependency: `traefik.tcp.middlewareTCPSpec`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`MiddlewareTCPSpec` 字段上下文 map
- output：`MiddlewareTCPSpec` YAML map 文本；必填缺失、互斥或校验失败中断
- ownership：本层负责 Spec 级取值、互斥判定与渲染；嵌套结构委托 Definitions 模板，不固定资源身份。

### Dependency: `traefik.tcp.middlewareTCP`

- availability：`unavailable`
- source：无
- operation：`add`
- input：ObjectMeta 字段与 `MiddlewareTCPSpec` 字段同层扁平上下文 map
- output：`apiVersion`/`kind`/`metadata`/`spec` 的 `MiddlewareTCP` YAML 文本；metadata 或 spec 缺失或为空时中断
- ownership：本层固定资源身份并委托 `definitions.objectMeta` 与 `traefik.tcp.middlewareTCPSpec`；不输出 status。

### Dependency: `traefik.tcp.serversTransportTCPSpec`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`ServersTransportTCPSpec` 字段上下文 map
- output：`ServersTransportTCPSpec` YAML map 文本；必填缺失、互斥或校验失败中断
- ownership：本层负责 Spec 级取值、互斥判定与渲染；嵌套结构委托 Definitions 模板，不固定资源身份。

### Dependency: `traefik.tcp.serversTransportTCP`

- availability：`unavailable`
- source：无
- operation：`add`
- input：ObjectMeta 字段与 `ServersTransportTCPSpec` 字段同层扁平上下文 map
- output：`apiVersion`/`kind`/`metadata`/`spec` 的 `ServersTransportTCP` YAML 文本；metadata 或 spec 缺失或为空时中断
- ownership：本层固定资源身份并委托 `definitions.objectMeta` 与 `traefik.tcp.serversTransportTCPSpec`；不输出 status。

### Dependency: `traefik.tls.tlsOptionSpec`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`TLSOptionSpec` 字段上下文 map
- output：`TLSOptionSpec` YAML map 文本；必填缺失、互斥或校验失败中断
- ownership：本层负责 Spec 级取值、互斥判定与渲染；嵌套结构委托 Definitions 模板，不固定资源身份。

### Dependency: `traefik.tls.tlsOption`

- availability：`unavailable`
- source：无
- operation：`add`
- input：ObjectMeta 字段与 `TLSOptionSpec` 字段同层扁平上下文 map
- output：`apiVersion`/`kind`/`metadata`/`spec` 的 `TLSOption` YAML 文本；metadata 或 spec 缺失或为空时中断
- ownership：本层固定资源身份并委托 `definitions.objectMeta` 与 `traefik.tls.tlsOptionSpec`；不输出 status。

### Dependency: `traefik.tls.tlsStoreSpec`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`TLSStoreSpec` 字段上下文 map
- output：`TLSStoreSpec` YAML map 文本；必填缺失、互斥或校验失败中断
- ownership：本层负责 Spec 级取值、互斥判定与渲染；嵌套结构委托 Definitions 模板，不固定资源身份。

### Dependency: `traefik.tls.tlsStore`

- availability：`unavailable`
- source：无
- operation：`add`
- input：ObjectMeta 字段与 `TLSStoreSpec` 字段同层扁平上下文 map
- output：`apiVersion`/`kind`/`metadata`/`spec` 的 `TLSStore` YAML 文本；metadata 或 spec 缺失或为空时中断
- ownership：本层固定资源身份并委托 `definitions.objectMeta` 与 `traefik.tls.tlsStoreSpec`；不输出 status。

### Dependency: `traefik.udp.ingressRouteUDPSpec`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`IngressRouteUDPSpec` 字段上下文 map
- output：`IngressRouteUDPSpec` YAML map 文本；必填缺失、互斥或校验失败中断
- ownership：本层负责 Spec 级取值、互斥判定与渲染；嵌套结构委托 Definitions 模板，不固定资源身份。

### Dependency: `traefik.udp.ingressRouteUDP`

- availability：`unavailable`
- source：无
- operation：`add`
- input：ObjectMeta 字段与 `IngressRouteUDPSpec` 字段同层扁平上下文 map
- output：`apiVersion`/`kind`/`metadata`/`spec` 的 `IngressRouteUDP` YAML 文本；metadata 或 spec 缺失或为空时中断
- ownership：本层固定资源身份并委托 `definitions.objectMeta` 与 `traefik.udp.ingressRouteUDPSpec`；不输出 status。

## 代码边界

### `templates/base/_env.tpl`

- access：`write`
- operations：在 `base.env` 顶层新增 `TRAEFIK` 常量子树
- writable-scopes：新增 `TRAEFIK.DURATION`、`TRAEFIK.DURATION_PART`、`TRAEFIK.STATUS` 三个键，不修改既有键

### `templates/base/_validate.tpl`

- access：`write`
- operations：扩展 `base.int.range` 三值形式支持 `nil` 省略单侧边界，并补充头部契约说明
- writable-scopes：`base.int.range` 的头部注释与三值分支；不修改 1/2 值分支与既有数值边界校验

### `templates/api-resources/Definitions/_ObjectMeta.tpl`

- access：`read`
- operations：通过 `include "definitions.objectMeta"` 渲染资源 metadata；不做修改

### `templates/extensions/traefik/Definitions/_Cookie.tpl`

- access：`write`
- operations：新增 `traefik.definitions.cookie` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_Sticky.tpl`

- access：`write`
- operations：新增 `traefik.definitions.sticky` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_HealthCheck.tpl`

- access：`write`
- operations：新增 `traefik.definitions.healthCheck` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_PassiveHealthCheck.tpl`

- access：`write`
- operations：新增 `traefik.definitions.passiveHealthCheck` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_ResponseForwarding.tpl`

- access：`write`
- operations：新增 `traefik.definitions.responseForwarding` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_IPStrategy.tpl`

- access：`write`
- operations：新增 `traefik.definitions.ipStrategy` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_SourceCriterion.tpl`

- access：`write`
- operations：新增 `traefik.definitions.sourceCriterion` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_MiddlewareRef.tpl`

- access：`write`
- operations：新增 `traefik.definitions.middlewareRef` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_Domain.tpl`

- access：`write`
- operations：新增 `traefik.definitions.domain` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_Options.tpl`

- access：`write`
- operations：新增 `traefik.definitions.options` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_Store.tpl`

- access：`write`
- operations：新增 `traefik.definitions.store` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_ProxyProtocol.tpl`

- access：`write`
- operations：新增 `traefik.definitions.proxyProtocol` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_SAN.tpl`

- access：`write`
- operations：新增 `traefik.definitions.san` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_RootCA.tpl`

- access：`write`
- operations：新增 `traefik.definitions.rootCA` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_Spiffe.tpl`

- access：`write`
- operations：新增 `traefik.definitions.spiffe` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_Service.tpl`

- access：`write`
- operations：新增 `traefik.definitions.service` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_ForwardAuthTLS.tpl`

- access：`write`
- operations：新增 `traefik.definitions.forwardAuthTLS` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_RedisTLS.tpl`

- access：`write`
- operations：新增 `traefik.definitions.redisTLS` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_Issuer.tpl`

- access：`write`
- operations：新增 `traefik.definitions.issuer` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_Subject.tpl`

- access：`write`
- operations：新增 `traefik.definitions.subject` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_Request.tpl`

- access：`write`
- operations：新增 `traefik.definitions.request` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_Response.tpl`

- access：`write`
- operations：新增 `traefik.definitions.response` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_Errors.tpl`

- access：`write`
- operations：新增 `traefik.definitions.errors` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_Fallback.tpl`

- access：`write`
- operations：新增 `traefik.definitions.fallback` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_MirrorService.tpl`

- access：`write`
- operations：新增 `traefik.definitions.mirrorService` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_Info.tpl`

- access：`write`
- operations：新增 `traefik.definitions.info` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_Redis.tpl`

- access：`write`
- operations：新增 `traefik.definitions.redis` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_AddPrefix.tpl`

- access：`write`
- operations：新增 `traefik.definitions.addPrefix` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_BasicAuth.tpl`

- access：`write`
- operations：新增 `traefik.definitions.basicAuth` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_Buffering.tpl`

- access：`write`
- operations：新增 `traefik.definitions.buffering` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_Chain.tpl`

- access：`write`
- operations：新增 `traefik.definitions.chain` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_CircuitBreaker.tpl`

- access：`write`
- operations：新增 `traefik.definitions.circuitBreaker` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_Compress.tpl`

- access：`write`
- operations：新增 `traefik.definitions.compress` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_ContentType.tpl`

- access：`write`
- operations：新增 `traefik.definitions.contentType` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_DigestAuth.tpl`

- access：`write`
- operations：新增 `traefik.definitions.digestAuth` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_EncodedCharacters.tpl`

- access：`write`
- operations：新增 `traefik.definitions.encodedCharacters` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_ErrorPage.tpl`

- access：`write`
- operations：新增 `traefik.definitions.errorPage` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_ForwardAuth.tpl`

- access：`write`
- operations：新增 `traefik.definitions.forwardAuth` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_GrpcWeb.tpl`

- access：`write`
- operations：新增 `traefik.definitions.grpcWeb` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_Headers.tpl`

- access：`write`
- operations：新增 `traefik.definitions.headers` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_InFlightReq.tpl`

- access：`write`
- operations：新增 `traefik.definitions.inFlightReq` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_MiddlewareIPAllowList.tpl`

- access：`write`
- operations：新增 `traefik.definitions.middlewareIPAllowList` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_MiddlewareIPWhiteList.tpl`

- access：`write`
- operations：新增 `traefik.definitions.middlewareIPWhiteList` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_PassTLSClientCert.tpl`

- access：`write`
- operations：新增 `traefik.definitions.passTLSClientCert` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_Plugin.tpl`

- access：`write`
- operations：新增 `traefik.definitions.plugin` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_RateLimit.tpl`

- access：`write`
- operations：新增 `traefik.definitions.rateLimit` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_RedirectRegex.tpl`

- access：`write`
- operations：新增 `traefik.definitions.redirectRegex` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_RedirectScheme.tpl`

- access：`write`
- operations：新增 `traefik.definitions.redirectScheme` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_ReplacePath.tpl`

- access：`write`
- operations：新增 `traefik.definitions.replacePath` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_ReplacePathRegex.tpl`

- access：`write`
- operations：新增 `traefik.definitions.replacePathRegex` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_Retry.tpl`

- access：`write`
- operations：新增 `traefik.definitions.retry` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_StripPrefix.tpl`

- access：`write`
- operations：新增 `traefik.definitions.stripPrefix` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_StripPrefixRegex.tpl`

- access：`write`
- operations：新增 `traefik.definitions.stripPrefixRegex` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_Tap.tpl`

- access：`write`
- operations：新增 `traefik.definitions.tap` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_InFlightConn.tpl`

- access：`write`
- operations：新增 `traefik.definitions.inFlightConn` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_MiddlewareTCPIPAllowList.tpl`

- access：`write`
- operations：新增 `traefik.definitions.middlewareTCPIPAllowList` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_MiddlewareTCPIPWhiteList.tpl`

- access：`write`
- operations：新增 `traefik.definitions.middlewareTCPIPWhiteList` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_HighestRandomWeight.tpl`

- access：`write`
- operations：新增 `traefik.definitions.highestRandomWeight` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_Weighted.tpl`

- access：`write`
- operations：新增 `traefik.definitions.weighted` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_Mirroring.tpl`

- access：`write`
- operations：新增 `traefik.definitions.mirroring` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_Failover.tpl`

- access：`write`
- operations：新增 `traefik.definitions.failover` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_IngressRouteRef.tpl`

- access：`write`
- operations：新增 `traefik.definitions.ingressRouteRef` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_ObjectReference.tpl`

- access：`write`
- operations：新增 `traefik.definitions.objectReference` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_Observability.tpl`

- access：`write`
- operations：新增 `traefik.definitions.observability` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_RespondingTimeouts.tpl`

- access：`write`
- operations：新增 `traefik.definitions.respondingTimeouts` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_ServiceUDP.tpl`

- access：`write`
- operations：新增 `traefik.definitions.serviceUDP` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_ServiceTCP.tpl`

- access：`write`
- operations：新增 `traefik.definitions.serviceTCP` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_RouteTCP.tpl`

- access：`write`
- operations：新增 `traefik.definitions.routeTCP` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_RouteUDP.tpl`

- access：`write`
- operations：新增 `traefik.definitions.routeUDP` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_IngressRouteTCPTLS.tpl`

- access：`write`
- operations：新增 `traefik.definitions.ingressRouteTCPTLS` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_ForwardingTimeouts.tpl`

- access：`write`
- operations：新增 `traefik.definitions.forwardingTimeouts` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_ServersTransportTCPTLS.tpl`

- access：`write`
- operations：新增 `traefik.definitions.serversTransportTCPTLS` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_ClientAuth.tpl`

- access：`write`
- operations：新增 `traefik.definitions.clientAuth` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_Certificate.tpl`

- access：`write`
- operations：新增 `traefik.definitions.certificate` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_DefaultCertificate.tpl`

- access：`write`
- operations：新增 `traefik.definitions.defaultCertificate` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_DefaultGeneratedCert.tpl`

- access：`write`
- operations：新增 `traefik.definitions.defaultGeneratedCert` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_Route.tpl`

- access：`write`
- operations：新增 `traefik.definitions.route` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/Definitions/_IngressRouteTLS.tpl`

- access：`write`
- operations：新增 `traefik.definitions.ingressRouteTLS` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/HTTP/_IngressRouteSpec.tpl`

- access：`write`
- operations：新增 `traefik.http.ingressRouteSpec` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/HTTP/_IngressRoute.tpl`

- access：`write`
- operations：新增 `traefik.http.ingressRoute` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/HTTP/_MiddlewareSpec.tpl`

- access：`write`
- operations：新增 `traefik.http.middlewareSpec` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/HTTP/_Middleware.tpl`

- access：`write`
- operations：新增 `traefik.http.middleware` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/HTTP/_ServersTransportSpec.tpl`

- access：`write`
- operations：新增 `traefik.http.serversTransportSpec` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/HTTP/_ServersTransport.tpl`

- access：`write`
- operations：新增 `traefik.http.serversTransport` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/HTTP/_TraefikServiceSpec.tpl`

- access：`write`
- operations：新增 `traefik.http.traefikServiceSpec` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/HTTP/_TraefikService.tpl`

- access：`write`
- operations：新增 `traefik.http.traefikService` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/TCP/_IngressRouteTCPSpec.tpl`

- access：`write`
- operations：新增 `traefik.tcp.ingressRouteTCPSpec` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/TCP/_IngressRouteTCP.tpl`

- access：`write`
- operations：新增 `traefik.tcp.ingressRouteTCP` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/TCP/_MiddlewareTCPSpec.tpl`

- access：`write`
- operations：新增 `traefik.tcp.middlewareTCPSpec` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/TCP/_MiddlewareTCP.tpl`

- access：`write`
- operations：新增 `traefik.tcp.middlewareTCP` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/TCP/_ServersTransportTCPSpec.tpl`

- access：`write`
- operations：新增 `traefik.tcp.serversTransportTCPSpec` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/TCP/_ServersTransportTCP.tpl`

- access：`write`
- operations：新增 `traefik.tcp.serversTransportTCP` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/TLS/_TLSOptionSpec.tpl`

- access：`write`
- operations：新增 `traefik.tls.tlsOptionSpec` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/TLS/_TLSOption.tpl`

- access：`write`
- operations：新增 `traefik.tls.tlsOption` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/TLS/_TLSStoreSpec.tpl`

- access：`write`
- operations：新增 `traefik.tls.tlsStoreSpec` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/TLS/_TLSStore.tpl`

- access：`write`
- operations：新增 `traefik.tls.tlsStore` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/UDP/_IngressRouteUDPSpec.tpl`

- access：`write`
- operations：新增 `traefik.udp.ingressRouteUDPSpec` 命名模板定义
- writable-scopes：整文件（新建）

### `templates/extensions/traefik/UDP/_IngressRouteUDP.tpl`

- access：`write`
- operations：新增 `traefik.udp.ingressRouteUDP` 命名模板定义
- writable-scopes：整文件（新建）

## 验证设计

- 真实依赖：全部 `base.*` 与 `definitions.objectMeta` 均使用仓库真实实现，无 fixture；修改后的 `templates/base/_env.tpl` 与 `templates/base/_validate.tpl` 必须以真实文件加载验证。
- 验证载体：在 `/tmp/sd-kube-chart/traefik-templates/` 建立最小 application Chart，依赖仓库 library Chart，入口模板按场景调用目标模板；证据写入 `/tmp/sd-kube-chart/traefik-templates/evidence/` 并保存汇总判定与输入清单摘要。
- 最小有效：10 个资源模板各以最小合法输入渲染，核对 `apiVersion`/`kind`/`metadata`/`spec`、无 `status`、无 `---`。
- 较完整有效：覆盖嵌套数组、共享结构（sticky 两处复现一致结果）、同名不同形模板（`ingressRouteTLS` 与 `serversTransportTCPTLS`）、互斥分支各选一个、IntOrString 整数与字符串形态、map 字段（`headers`/`statusRewrites`/`plugin`）、布尔与枚举大小写归一化、未声明字段忽略、`base.int.range` 单侧边界（`(list 5 nil 10)` 通过、`(list 5 nil 3)` 与两侧均为 `nil` 中断）。
- 关键失败：Spec 缺失或空、`routes` 与嵌套必填缺失；非法枚举；int 上下界越界（`circuitBreaker.responseCode` 99/600、`proxyProtocol.version` 0/3、`priority` 越上界、`-1` 下界字段取 -2）；duration 不匹配与状态码数组非法元素；CEL 违反（`respondingTimeouts` 全缺、`readTimeout` 大于 `writeTimeout`、`addPrefix.prefix` 无前导斜杠、`rootCA` 同时含 `secret` 与 `configMap`）；`routes` 超过 100000 项；互斥组 0 个与多个分支；map 值类型非法；数组字段传入非数组；失败消息前缀与字段路径。
- 正则常量边界：`TRAEFIK.DURATION` 覆盖纯整数、单段单位、多段组合（如 `1h30m`）、小数点与非法单位；`TRAEFIK.STATUS` 覆盖单码、逗号列表、区间与非法字符；`TRAEFIK.DURATION_PART` 验证多段解析与无单位段。
- 同名不同形与全部 78 个 Definitions 模板可经父资源场景或直接调用覆盖，验证输出为 YAML map 字段片段。
