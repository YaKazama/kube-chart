# Gateway API Gateway设计

## 技术目标

- capability：`gateway-api.infrastructure.gateway`
- artifact-type：Helm library Chart 命名模板与共用正则常量
- target：`templates/extensions/gateway-api/Infrastructure/_Gateway.tpl`

## 设计决策

### Decision: Gateway 资源入口与元数据委托

- requirements：`Gateway 资源输出与元数据`
- choice：入口固定 `apiVersion`/`kind`，委托 `definitions.objectMeta` 渲染 `metadata`，透传上下文委托 `gateway-api.infrastructure.gatewaySpec`，忽略 `status`。
- rationale：与现有 Gateway API 资源模板保持同一身份控制和元数据契约，并隔离 spec 处理。

### Decision: GatewaySpec 字段编排与数组约束

- requirements：`GatewaySpec 字段顺序与必填约束`、`GatewaySpecAddress 地址项校验`
- choice：GatewaySpec 按官方字段顺序取值、校验并委托子模板；`listeners` 校验 1～64 与名称唯一，`addresses` 校验最多 16 项并保持输入顺序。
- rationale：集中必填、数量上限和跨字段约束，子模板只负责自身字段片段的原生结构校验。

### Decision: 原生输入边界与外部共享定义复用

- requirements：`Gateway 原生结构输入边界`、`HTTPExternalAuthFilter 与 LocalObjectReference 原生引用`
- choice：新的 Gateway 定义只接受对象/数组；复用只接收对象的结构模板；`externalAuth` 在委托 `httpExternalAuthFilter` 前校验其字段不含字符串简写。
- rationale：满足 Gateway 只处理原生结构的意图，同时复用已有共享定义的字段校验与渲染。

### Decision: Listener 协议归一化与跨字段约束

- requirements：`Listener 字段与跨字段约束`
- choice：核心协议值忽略大小写归一化为官方大写，自定义 `<dns-subdomain>/<path>` 按官方模式校验并保留；据归一化协议判定 `tls` 必填/禁止以及 `filters` 仅允许 `HTTP`/`HTTPS`。
- rationale：协议不是封闭枚举，需支持官方自定义协议，同时保留 Core 协议的大小写兼容输入。

### Decision: LabelSelector 原生实现

- requirements：`LabelSelector 原生选择器`
- choice：新增 `gateway-api.definitions.labelSelector` 输出 `matchExpressions`、`matchLabels`；逐个校验原生对象项后委托 `definitions.labelSelectorRequirement`，不接受字符串简写元素。
- rationale：现有 `definitions.labelSelector` 要求 `matchLabels` 且接受字符串简写，不满足 Gateway 的原生结构与官方可选语义。

### Decision: ListenerFilter union 与互斥

- requirements：`ListenerFilters 与 ListenerFilter 过滤链`
- choice：按 `type` 驱动 `externalAuth`/`extensionRef` 二选一；两者同存、都缺或与 `type` 不对应均中断，保持 `requests` 顺序。
- rationale：直接表达官方 discriminated union 语义和互斥唯一要求。

### Decision: TLS 配置与默认模式

- requirements：`GatewayTLSConfig 与 FrontendTLSConfig`、`ListenerTLSConfig 与 SecretObjectReference`、`FrontendTLSValidation 与 ObjectReference`
- choice：`ListenerTLSConfig.mode` 缺省按 `Terminate` 判定并据此要求 `certificateRefs` 非空；`frontend.default` 与 `tls` 允许空 `TLSConfig` 输出 `{}`；`perPort` 校验端口唯一。
- rationale：遵循官方默认值、条件必填与 perPort 唯一端口语义，同时保持空 TLSConfig 的合法输出。

### Decision: 新增正则常量与既有常量复用

- requirements：`GatewaySpec 字段顺序与必填约束`、`GatewaySpecAddress 地址项校验`、`GatewayInfrastructure 基础设施配置`
- choice：在 `base.env` 的 `GATEWAY.GATEWAY` 下新增 `PROTOCOL`、`ADDRESS_TYPE`、`LABEL_VALUE`；其余复用 `GATEWAY.SECTION_NAME`、`GATEWAY.HOSTNAME`、`GATEWAY.KIND`、`GATEWAY.NAMESPACE`、`GATEWAY.BACKEND_TLS_POLICY.ANNOTATION_KEY`、`RFC.RFC1123_SUBDOMAIN`。
- rationale：集中固定正则，避免业务模板内联，并复用已存在的同类表达式。

### Decision: 引用结构与输出类型

- requirements：`AllowedListeners 与 ListenerNamespaces 命名空间选择`、`AllowedRoutes 与 RouteGroupKind`、`FrontendTLSValidation 与 ObjectReference`
- choice：`SecretObjectReference`、`ObjectReference`、`LocalParametersReference`、`RouteGroupKind` 各自成定义；map/list 子模板输出经 YAML 恢复与错误检查后由 `base.map`/`base.slice` 渲染。
- rationale：与 Gateway API 官方结构边界和项目文件命名规则一致，统一类型门禁与字段顺序。

## 依赖契约

### Dependency: `definitions.objectMeta`

- availability：existing
- source：`templates/api-resources/Definitions/_ObjectMeta.tpl`
- operation：consume
- input：当前资源上下文 map，包含名称等元数据字段与 `_kind`、`_rkind`。
- output：ObjectMeta YAML 字段片段，非法时中断。
- ownership：ObjectMeta 负责元数据字段渲染；Gateway 入口只固定身份并在委托前移除 `_pkind`。

### Dependency: `gateway-api.definitions.httpExternalAuthFilter`

- availability：existing
- source：`templates/extensions/gateway-api/Definitions/_HTTPExternalAuthFilter.tpl`
- operation：consume
- input：已确认不含字符串简写字段的 HTTPExternalAuthFilter map。
- output：HTTPExternalAuthFilter YAML 字段片段；字段非法或互斥冲突时中断。
- ownership：本模板负责原生类型守卫；共享定义负责字段顺序、枚举和结构化渲染。

### Dependency: `gateway-api.definitions.localObjectReference`

- availability：existing
- source：`templates/extensions/gateway-api/Definitions/_LocalObjectReference.tpl`
- operation：consume
- input：已确认是对象 map 的 LocalObjectReference。
- output：LocalObjectReference YAML 字段片段；字段缺失或非法时中断。
- ownership：ListenerFilter 负责对象类型判定；共享定义负责 group、kind、name 校验。

### Dependency: `definitions.labelSelectorRequirement`

- availability：existing
- source：`templates/api-resources/Definitions/_LabelSelectorRequirement.tpl`
- operation：consume
- input：已通过原生对象与 operator/values 适用性检查的单条 LabelSelectorRequirement map。
- output：LabelSelectorRequirement YAML 字段片段；字段非法时中断。
- ownership：Gateway LabelSelector 负责 values 类型与适用性；共享定义负责 key、operator、values 基础渲染。

### Dependency: `base.get`

- availability：existing
- source：`templates/base/_get.tpl`
- operation：consume
- input：`list <上下文> <路径> [dict]`，必填字段传 `required=true`。
- output：YAML 字符串；缺失时为空，非法时中断。
- ownership：负责来源优先级、别名和必填校验；Gateway 模板提供路径与字段语义。

### Dependency: `base.field`

- availability：existing
- source：`templates/base/_field.tpl`
- operation：consume
- input：`list <key> <value> [渲染模板] [允许值列表]`。
- output：YAML 字段片段；类型或枚举非法时中断。
- ownership：负责字段输出、缩进与最终类型门禁；Gateway 模板决定生效条件与调用模板。

### Dependency: `base 转换与 YAML 保护能力`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- input：`base.string.normalize`、`base.string.enum`、`base.isFromYamlError`、`base.isFromYamlArrayError`、`base.rawString` 的既定入参。
- output：归一化字符串、错误标记或原始字符串渲染。
- ownership：核心能力负责转换和错误保护；Gateway 模板负责分支与失败消息。

### Dependency: `base 类型与集合渲染能力`

- availability：existing
- source：`templates/base/_types.tpl`
- operation：consume
- input：`base.map`、`base.slice`、`base.int`、`base.string`、`base.bool` 的既定入参。
- output：对应类型 YAML 字段渲染；非法类型中断。
- ownership：核心能力负责最终类型门禁；Gateway 模板负责数据归一化。

### Dependency: `base 标量整数能力`

- availability：existing
- source：`templates/base/_scalar.tpl`
- operation：consume
- input：原始标量文本。
- output：`base.scalar.int` 的十进制整数字符串或空值。
- ownership：核心能力负责 YAML 标量与整数归一化；Gateway 模板负责范围和必填。

### Dependency: `base 校验能力`

- availability：existing
- source：`templates/base/_validate.tpl`
- operation：consume
- input：整数或整数文本，以及范围参数。
- output：`base.port` 与 `base.int.range` 的校验后整数；越界中断。
- ownership：核心能力负责端口与整数范围检查；Gateway 模板负责字段路径上下文。

### Dependency: `base Kubernetes 辅助能力`

- availability：existing
- source：`templates/base/_k8s.tpl`
- operation：consume
- input：`base.namespace` 上下文或 `base.labelKey` 的 `[key, template, path]`。
- output：命名空间或通过语法校验的标签键；非法中断。
- ownership：核心能力负责 Kubernetes 通用校验；Gateway 模板负责调用边界。

### Dependency: `base.env`

- availability：existing
- source：`templates/base/_env.tpl`
- operation：update
- input：无；通过 `include "base.env" "" | fromYaml` 读取常量 Map。
- output：常量 YAML Map，新增 `GATEWAY.GATEWAY.PROTOCOL`、`ADDRESS_TYPE`、`LABEL_VALUE`。
- ownership：base.env 集中维护正则常量；Gateway 模板只读取锁定键。

### Dependency: `gateway-api.infrastructure.gateway`

- availability：unavailable
- source：无
- operation：add
- input：包含 ObjectMeta 与 GatewaySpec 字段的可写 map 上下文。
- output：完整 Gateway YAML 字符串，不含 status。
- ownership：本模板负责固定身份、元数据与 spec 委托。

### Dependency: `gateway-api.infrastructure.gatewaySpec`

- availability：unavailable
- source：无
- operation：add
- input：GatewaySpec 字段直接位于 `.` 的 map。
- output：GatewaySpec YAML 字段片段；必填或字段非法时中断。
- ownership：本模板负责 GatewaySpec 字段顺序、数组数量与子模板委托。

### Dependency: `gateway-api.definitions.listener`

- availability：unavailable
- source：无
- operation：add
- input：单个 Listener 对象 map。
- output：Listener YAML 字段片段；字段或跨字段约束非法时中断。
- ownership：本模板负责 Listener 字段顺序、协议归一化、tls/filters 跨字段约束。

### Dependency: `gateway-api.definitions.listenerTLSConfig`

- availability：unavailable
- source：无
- operation：add
- input：ListenerTLSConfig 对象 map。
- output：ListenerTLSConfig YAML 字段片段；条件必填或字段非法时中断。
- ownership：本模板负责 mode 默认语义、certificateRefs 条件必填与 options 校验。

### Dependency: `gateway-api.definitions.listenerFilters`

- availability：unavailable
- source：无
- operation：add
- input：ListenerFilters 对象 map。
- output：ListenerFilters YAML 字段片段；requests 超限或元素非法时中断。
- ownership：本模板负责 requests 数量、顺序与子模板委托。

### Dependency: `gateway-api.definitions.listenerFilter`

- availability：unavailable
- source：无
- operation：add
- input：单个 ListenerFilter 对象 map。
- output：ListenerFilter YAML 字段片段；type 与字段互斥冲突时中断。
- ownership：本模板负责 type 归一化、union 校验和 externalAuth 原生类型守卫。

### Dependency: `gateway-api.definitions.allowedRoutes`

- availability：unavailable
- source：无
- operation：add
- input：AllowedRoutes 对象 map。
- output：AllowedRoutes YAML 字段片段；字段非法时中断。
- ownership：本模板负责 namespaces/kinds 顺序与数组数量校验。

### Dependency: `gateway-api.definitions.routeNamespaces`

- availability：unavailable
- source：无
- operation：add
- input：RouteNamespaces 对象 map。
- output：RouteNamespaces YAML 字段片段；from 为 Selector 缺 selector 时中断。
- ownership：本模板负责 from 枚举、selector 条件必填与 LabelSelector 委托。

### Dependency: `gateway-api.definitions.routeGroupKind`

- availability：unavailable
- source：无
- operation：add
- input：单个 RouteGroupKind 对象 map。
- output：RouteGroupKind YAML 字段片段；group/kind 非法时中断。
- ownership：本模板负责 group、kind 的校验与顺序。

### Dependency: `gateway-api.definitions.gatewaySpecAddress`

- availability：unavailable
- source：无
- operation：add
- input：GatewaySpecAddress 对象 map。
- output：GatewaySpecAddress YAML 字段片段；字段非法时中断。
- ownership：本模板负责 type、value、routability 校验与顺序。

### Dependency: `gateway-api.definitions.gatewayInfrastructure`

- availability：unavailable
- source：无
- operation：add
- input：GatewayInfrastructure 对象 map。
- output：GatewayInfrastructure YAML 字段片段；labels/annotations/parametersRef 非法时中断。
- ownership：本模板负责基础设施字段顺序、数量与约束校验。

### Dependency: `gateway-api.definitions.localParametersReference`

- availability：unavailable
- source：无
- operation：add
- input：LocalParametersReference 对象 map。
- output：LocalParametersReference YAML 字段片段；必填或格式非法时中断。
- ownership：本模板负责 group、kind、name 校验与顺序。

### Dependency: `gateway-api.definitions.allowedListeners`

- availability：unavailable
- source：无
- operation：add
- input：AllowedListeners 对象 map。
- output：AllowedListeners YAML 字段片段；namespaces 非法时中断。
- ownership：本模板负责 namespaces 委托。

### Dependency: `gateway-api.definitions.listenerNamespaces`

- availability：unavailable
- source：无
- operation：add
- input：ListenerNamespaces 对象 map。
- output：ListenerNamespaces YAML 字段片段；from 为 Selector 缺 selector 时中断。
- ownership：本模板负责 from 枚举、selector 条件必填与 LabelSelector 委托。

### Dependency: `gateway-api.definitions.gatewayTLSConfig`

- availability：unavailable
- source：无
- operation：add
- input：GatewayTLSConfig 对象 map。
- output：GatewayTLSConfig YAML 字段片段；子结构非法时中断。
- ownership：本模板负责 backend/frontend 顺序与委托。

### Dependency: `gateway-api.definitions.gatewayBackendTLS`

- availability：unavailable
- source：无
- operation：add
- input：GatewayBackendTLS 对象 map。
- output：GatewayBackendTLS YAML 字段片段；clientCertificateRef 非法时中断。
- ownership：本模板负责 clientCertificateRef 委托。

### Dependency: `gateway-api.definitions.frontendTLSConfig`

- availability：unavailable
- source：无
- operation：add
- input：FrontendTLSConfig 对象 map。
- output：FrontendTLSConfig YAML 字段片段；default 缺失或 perPort 非法时中断。
- ownership：本模板负责 default 必填、perPort 数量与端口唯一校验。

### Dependency: `gateway-api.definitions.tlsConfig`

- availability：unavailable
- source：无
- operation：add
- input：TLSConfig 对象 map。
- output：TLSConfig YAML 字段片段；validation 非法时中断。
- ownership：本模板负责 validation 委托。

### Dependency: `gateway-api.definitions.tlsPortConfig`

- availability：unavailable
- source：无
- operation：add
- input：TLSPortConfig 对象 map。
- output：TLSPortConfig YAML 字段片段；port 或 tls 非法时中断。
- ownership：本模板负责 port、tls 校验与顺序。

### Dependency: `gateway-api.definitions.frontendTLSValidation`

- availability：unavailable
- source：无
- operation：add
- input：FrontendTLSValidation 对象 map。
- output：FrontendTLSValidation YAML 字段片段；引用或枚举非法时中断。
- ownership：本模板负责 caCertificateRefs 数量、mode 归一化与 ObjectReference 委托。

### Dependency: `gateway-api.definitions.secretObjectReference`

- availability：unavailable
- source：无
- operation：add
- input：SecretObjectReference 对象 map。
- output：SecretObjectReference YAML 字段片段；字段非法时中断。
- ownership：本模板负责 group、kind、name、namespace 校验与顺序。

### Dependency: `gateway-api.definitions.objectReference`

- availability：unavailable
- source：无
- operation：add
- input：ObjectReference 对象 map。
- output：ObjectReference YAML 字段片段；必填或格式非法时中断。
- ownership：本模板负责 group、kind、name、namespace 校验与顺序。

### Dependency: `gateway-api.definitions.labelSelector`

- availability：unavailable
- source：无
- operation：add
- input：LabelSelector 对象 map。
- output：LabelSelector YAML 字段片段；原生对象或字段非法时中断。
- ownership：本模板负责原生选择器字段顺序、元素与 values 适用性校验。

## 代码边界

### `templates/base/_env.tpl`

- access：write
- operations：在 `GATEWAY.GATEWAY` 常量块新增 `PROTOCOL`、`ADDRESS_TYPE`、`LABEL_VALUE`。
- writable-scopes：`GATEWAY.GATEWAY` 常量块。

### `templates/extensions/gateway-api/Infrastructure/_Gateway.tpl`

- access：write
- operations：新建 Gateway 顶层资源模板。
- writable-scopes：整文件（新建）。

### `templates/extensions/gateway-api/Infrastructure/_GatewaySpec.tpl`

- access：write
- operations：新建 GatewaySpec 字段模板。
- writable-scopes：整文件（新建）。

### `templates/extensions/gateway-api/Definitions/_Listener.tpl`

- access：write
- operations：新建 Listener 结构模板。
- writable-scopes：整文件（新建）。

### `templates/extensions/gateway-api/Definitions/_ListenerTLSConfig.tpl`

- access：write
- operations：新建 ListenerTLSConfig 结构模板。
- writable-scopes：整文件（新建）。

### `templates/extensions/gateway-api/Definitions/_ListenerFilters.tpl`

- access：write
- operations：新建 ListenerFilters 结构模板。
- writable-scopes：整文件（新建）。

### `templates/extensions/gateway-api/Definitions/_ListenerFilter.tpl`

- access：write
- operations：新建 ListenerFilter union 结构模板。
- writable-scopes：整文件（新建）。

### `templates/extensions/gateway-api/Definitions/_AllowedRoutes.tpl`

- access：write
- operations：新建 AllowedRoutes 结构模板。
- writable-scopes：整文件（新建）。

### `templates/extensions/gateway-api/Definitions/_RouteNamespaces.tpl`

- access：write
- operations：新建 RouteNamespaces 结构模板。
- writable-scopes：整文件（新建）。

### `templates/extensions/gateway-api/Definitions/_RouteGroupKind.tpl`

- access：write
- operations：新建 RouteGroupKind 结构模板。
- writable-scopes：整文件（新建）。

### `templates/extensions/gateway-api/Definitions/_GatewaySpecAddress.tpl`

- access：write
- operations：新建 GatewaySpecAddress 结构模板。
- writable-scopes：整文件（新建）。

### `templates/extensions/gateway-api/Definitions/_GatewayInfrastructure.tpl`

- access：write
- operations：新建 GatewayInfrastructure 结构模板。
- writable-scopes：整文件（新建）。

### `templates/extensions/gateway-api/Definitions/_LocalParametersReference.tpl`

- access：write
- operations：新建 LocalParametersReference 结构模板。
- writable-scopes：整文件（新建）。

### `templates/extensions/gateway-api/Definitions/_AllowedListeners.tpl`

- access：write
- operations：新建 AllowedListeners 结构模板。
- writable-scopes：整文件（新建）。

### `templates/extensions/gateway-api/Definitions/_ListenerNamespaces.tpl`

- access：write
- operations：新建 ListenerNamespaces 结构模板。
- writable-scopes：整文件（新建）。

### `templates/extensions/gateway-api/Definitions/_GatewayTLSConfig.tpl`

- access：write
- operations：新建 GatewayTLSConfig 结构模板。
- writable-scopes：整文件（新建）。

### `templates/extensions/gateway-api/Definitions/_GatewayBackendTLS.tpl`

- access：write
- operations：新建 GatewayBackendTLS 结构模板。
- writable-scopes：整文件（新建）。

### `templates/extensions/gateway-api/Definitions/_FrontendTLSConfig.tpl`

- access：write
- operations：新建 FrontendTLSConfig 结构模板。
- writable-scopes：整文件（新建）。

### `templates/extensions/gateway-api/Definitions/_TLSConfig.tpl`

- access：write
- operations：新建 TLSConfig 结构模板。
- writable-scopes：整文件（新建）。

### `templates/extensions/gateway-api/Definitions/_TLSPortConfig.tpl`

- access：write
- operations：新建 TLSPortConfig 结构模板。
- writable-scopes：整文件（新建）。

### `templates/extensions/gateway-api/Definitions/_FrontendTLSValidation.tpl`

- access：write
- operations：新建 FrontendTLSValidation 结构模板。
- writable-scopes：整文件（新建）。

### `templates/extensions/gateway-api/Definitions/_SecretObjectReference.tpl`

- access：write
- operations：新建 SecretObjectReference 结构模板。
- writable-scopes：整文件（新建）。

### `templates/extensions/gateway-api/Definitions/_ObjectReference.tpl`

- access：write
- operations：新建 ObjectReference 结构模板。
- writable-scopes：整文件（新建）。

### `templates/extensions/gateway-api/Definitions/_LabelSelector.tpl`

- access：write
- operations：新建 Gateway 原生 LabelSelector 结构模板。
- writable-scopes：整文件（新建）。

## 验证设计

- 在 `/tmp/sd-kube-chart/gateway-api-gateway/` 构造最小 application Chart，真实依赖本仓库 library Chart，使用 `helm template` 依次渲染最小 Gateway、覆盖全部字段的完整原生 Gateway、以及关键失败输入。
- 真实依赖包括 `templates/base/`、`definitions.objectMeta`、`gateway-api.definitions.httpExternalAuthFilter`、`gateway-api.definitions.localObjectReference`、`definitions.labelSelectorRequirement` 与全部新增 Gateway 模板；不得以同名 fixture 替代。
- 成功场景覆盖字段顺序、数组顺序、显式空 `group`、空 TLSConfig `{}`、零/边界端口、自定义协议、自定义 AddressType/Routability、LabelSelector 原生对象、ListenerFilter 两种 union 分支与 perPort 多端口。
- 失败场景覆盖缺失必填、数组超限、重复 Listener 名称与重复 perPort、协议与 tls/filters 冲突、Terminate 缺证书、互斥字段与 type 不对应、字符串简写/空白/null 非对象输入、格式与枚举非法、保留 `k8s.io` 前缀。
- 证据按任务规则保存到 `/tmp/sd-kube-chart/gateway-api-gateway/evidence/`，记录真实源码与临时副本对应关系、文件 SHA-256、Helm 版本、命令、退出码、关键输出与判定。
