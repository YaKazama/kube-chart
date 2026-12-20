# Gateway API GRPCRoute 模板设计

## 技术目标

- capability：`gateway-api.routing.grpcRoute`
- artifact-type：`helm-library-template`
- target：`templates/extensions/gateway-api/Routing/_GRPCRoute.tpl`

## 设计决策

### Decision: 资源入口与扁平 Spec

- requirements：`GRPCRoute 资源入口与扁平 Spec 渲染`
- choice：顶层模板固定渲染 `apiVersion`、`kind`，委托 `definitions.objectMeta` 渲染 `metadata`，再以当前平铺上下文委托 `gateway-api.routing.grpcRouteSpec` 渲染 `spec`，不读取嵌套 `spec` 键。
- rationale：与既有路由模板保持一致，维持字段提级、身份键与错误收口语义。

### Decision: 顶层字段与共享 ParentReference

- requirements：`GRPCRouteSpec 顶层字段`
- choice：`parentRefs` 复用现有 ParentReference 定义与 `.normalize` 并沿用同父选择一致性校验；`useDefaultGateways` 用枚举归一化；`hostnames` 小写校验并拒绝 IP；`rules` 只接受原生数组。
- rationale：复用既有 Gateway API 引用能力，避免重复实现同一字段契约。

### Decision: Rule 与 Match 分层

- requirements：`GRPCRouteRule 与 matches`
- choice：`grpcRouteRule` 负责规则名称唯一性与字段编排；`grpcRouteMatch` 委托 `grpcMethodMatch` 与 `grpcHeaderMatch`，类型与值由对应 Definition 归一化与校验。
- rationale：按官方 GRPCRouteRule/Match 类型拆分边界，复用匹配字段实现。

### Decision: Method 与 Header 简写解析

- requirements：`GRPCRouteRule 与 matches`
- choice：`method` 按空格/逗号拆段，首段匹配枚举时作为 `type`，其余依次为 `service`、`method`；`header` 按 `[type] <name=value>` 匹配，`=` 分隔名称与值；缺失类型不补默认值。
- rationale：与既定抽象字符串习惯一致，且通过原生 map 保留无歧义输入能力。

### Decision: 过滤器统一管线与互斥校验

- requirements：`GRPCRouteFilter 与过滤配置`
- choice：`grpcRouteFilter` 校验 `type` 与唯一非空字段的对应关系并渲染；`grpcRouteFilter.normalize` 按箭头拆分类型后委托 header/mirror/extension 对应定义；`httpHeaderFilter` 与 `httpRequestMirrorFilter` 各自校验内部互斥与范围。
- rationale：把类型分派和配置校验分层，规则与 backendRef 过滤共享同一实现。

### Decision: HeaderFilter 与 Mirror 子配置

- requirements：`GRPCRouteFilter 与过滤配置`
- choice：`httpHeaderFilter` 以 `set`/`add`/`remove` 三个动作数组渲染，并在同一过滤器内按大小写不敏感 header 名称互斥去重；`httpRequestMirrorFilter` 复用 `backendRef` 校验，`percent` 与 `fraction` 互斥。
- rationale：对应官方 HTTPHeaderFilter 与 HTTPRequestMirrorFilter 字段约束，复用已有引用字段校验。

### Decision: GRPCBackendRef 复用 BackendRef

- requirements：`GRPCBackendRef 与 backendRefs`
- choice：`grpcBackendRef` 通过现有 `backendRef` 渲染基础引用字段，再附加按 `grpcRouteFilter` 处理的 `filters`；字符串简写先剥离可选 `filters (...)` 后缀，基础部分交 `backendRef.normalize` 解析。
- rationale：复用已验证的 BackendRef 字段规则，只扩展 GRPCBackendRef 独有的 filters。

### Decision: SessionPersistence 互斥与简写

- requirements：`SessionPersistence`
- choice：原生与简写统一归一化为 `SessionPersistence` 映射；校验 `cookie`/`header` 互斥、Duration 格式与 `Permanent` cookie 的 timeout 要求；原生对象不强制 `type` 与字段匹配。
- rationale：遵循官方字段约束及已确认的宽松原生语义，避免在模板层新增未要求限制。

### Decision: 数组清洗与数量边界

- requirements：`数组元素清洗与数量上限计数`
- choice：各数组在归一化后丢弃空项与重复项再计数；标准上限为 `parentRefs` 32、`hostnames`/`rules`/`filters`/`backendRefs`/`headers`/HTTPHeaderFilter 动作 16、`matches` 64、内嵌 filters 4。
- rationale：统一去空去重和官方数量边界，使失败点集中在各字段闭环内。

### Decision: 正则常量集中管理

- requirements：适用工程规则 `openspec/rules/helm-regex.md`
- choice：在 `base.env` 的 `GATEWAY.GRPC_ROUTE` 下新增 `HEADER_MATCH`、`FILTER_ARROW`、`FILTER_ACTION`、`FILTER_MIRROR`、`BACKEND_REF_FILTERS`、`HEADER_PAIR`、`SESSION_PERSISTENCE_COOKIE`、`SESSION_PERSISTENCE_HEADER`、`HEADER_NAME`、`DURATION`。
- rationale：遵循正则集中契约，不内联或复制表达式，也不改动既有键。

## 依赖契约

### Dependency: `base.env`

- availability：`existing`
- source：`templates/base/_env.tpl`
- operation：`update`
- input：任意占位值；不读取内容。
- output：常量 YAML Map；在 `GATEWAY` 下新增 `GRPC_ROUTE` 子树（`HEADER_MATCH`、`FILTER_ARROW`、`FILTER_ACTION`、`FILTER_MIRROR`、`BACKEND_REF_FILTERS`、`HEADER_PAIR`、`SESSION_PERSISTENCE_COOKIE`、`SESSION_PERSISTENCE_HEADER`、`HEADER_NAME`、`DURATION`），既有键保持不变。
- ownership：`base.env` 只声明常量；新常量的格式语义与调用归属由本 change 的 GRPCRoute 模板负责。

### Dependency: `definitions.objectMeta`

- availability：`existing`
- operation：`consume`
- 契约：`templates/api-resources/Definitions/_ObjectMeta.tpl` 的 `definitions.objectMeta` 整体契约，本次无差异。

### Dependency: `gateway-api.definitions.parentReference`

- availability：`existing`
- operation：`consume`
- 契约：`templates/extensions/gateway-api/Definitions/_ParentReference.tpl` 的 `gateway-api.definitions.parentReference` 整体契约，本次无差异。

### Dependency: `gateway-api.definitions.parentReference.normalize`

- availability：`existing`
- operation：`consume`
- 契约：`templates/extensions/gateway-api/Definitions/_ParentReference.tpl` 的 `.normalize` 整体契约，本次无差异。

### Dependency: `gateway-api.definitions.backendRef`

- availability：`existing`
- operation：`consume`
- 契约：`templates/extensions/gateway-api/Definitions/_BackendRef.tpl` 的 `gateway-api.definitions.backendRef` 整体契约，本次无差异。

### Dependency: `gateway-api.definitions.backendRef.normalize`

- availability：`existing`
- operation：`consume`
- 契约：`templates/extensions/gateway-api/Definitions/_BackendRef.tpl` 的 `.normalize` 整体契约，本次无差异。

### Dependency: `gateway-api.definitions.localObjectReference`

- availability：`existing`
- operation：`consume`
- 契约：`templates/extensions/gateway-api/Definitions/_LocalObjectReference.tpl` 的 `gateway-api.definitions.localObjectReference` 整体契约，本次无差异。

### Dependency: `gateway-api.definitions.localObjectReference.normalize`

- availability：`existing`
- operation：`consume`
- 契约：`templates/extensions/gateway-api/Definitions/_LocalObjectReference.tpl` 的 `.normalize` 整体契约，本次无差异。

### Dependency: `base.get`

- availability：`existing`
- operation：`consume`
- 契约：`openspec/references/core-capabilities.md` 的 `base.get`，本次无差异。

### Dependency: `base.field`

- availability：`existing`
- operation：`consume`
- 契约：`openspec/references/core-capabilities.md` 的 `base.field`，本次无差异。

### Dependency: `base.map`

- availability：`existing`
- operation：`consume`
- 契约：`openspec/references/core-capabilities.md` 的 `base.field` 与渲染模板契约，本次无差异。

### Dependency: `base.slice`

- availability：`existing`
- operation：`consume`
- 契约：`openspec/references/core-capabilities.md` 的 `base.field` 与渲染模板契约，本次无差异。

### Dependency: `base.rawString`

- availability：`existing`
- operation：`consume`
- 契约：`templates/base/_convert.tpl` 的 `base.rawString` 整体契约，本次无差异。

### Dependency: `base.string.normalize`

- availability：`existing`
- operation：`consume`
- 契约：`openspec/references/core-capabilities.md` 的 YAML 标量归一化，本次无差异。

### Dependency: `base.string.enum`

- availability：`existing`
- operation：`consume`
- 契约：`openspec/references/core-capabilities.md` 的 YAML 标量归一化与枚举归一化，本次无差异。

### Dependency: `base.scalar.int`

- availability：`existing`
- operation：`consume`
- 契约：`openspec/references/core-capabilities.md` 的 YAML 标量归一化，本次无差异。

### Dependency: `base.int`

- availability：`existing`
- operation：`consume`
- 契约：`templates/base/_types.tpl` 的 `base.int` 整体契约，本次无差异。

### Dependency: `base.int.range`

- availability：`existing`
- operation：`consume`
- 契约：`templates/base/_validate.tpl` 的 `base.int.range` 整体契约，本次无差异。

### Dependency: `base.isFromYamlError`

- availability：`existing`
- operation：`consume`
- 契约：`openspec/references/core-capabilities.md` 的 YAML 解析保护，本次无差异。

### Dependency: `base.isFromYamlArrayError`

- availability：`existing`
- operation：`consume`
- 契约：`openspec/references/core-capabilities.md` 的 YAML 解析保护，本次无差异。

### Dependency: `base.namespace`

- availability：`existing`
- operation：`consume`
- 契约：`templates/base/_k8s.tpl` 的 `base.namespace` 整体契约，本次无差异。

### Dependency: `gateway-api.routing.grpcRoute`

- availability：`unavailable`
- source：无
- operation：`add`
- input：可写 map 上下文，包含 ObjectMeta 字段与扁平 GRPCRouteSpec 字段。
- output：包含 `apiVersion`、`kind`、`metadata` 与 `spec` 的 GRPCRoute YAML 字符串；子模板输出异常时中断。
- ownership：固定资源身份、委托 metadata 与 spec 并封装成单个资源。

### Dependency: `gateway-api.routing.grpcRouteSpec`

- availability：`unavailable`
- source：无
- operation：`add`
- input：上下文 map，GRPCRouteSpec 字段位于 `.`，与 metadata 字段同层。
- output：GRPCRouteSpec YAML 字段片段；字段非法时中断，全部字段未设置时返回空内容。
- ownership：`parentRefs`、`useDefaultGateways`、`hostnames`、`rules` 的归一化、数量校验与委托。

### Dependency: `gateway-api.definitions.grpcRouteRule`

- availability：`unavailable`
- source：无
- operation：`add`
- input：单个 GRPCRouteRule map。
- output：GRPCRouteRule YAML 字段片段；字段非法时中断，空规则返回空内容。
- ownership：规则名称、matches、filters、backendRefs、sessionPersistence 的编排与校验。

### Dependency: `gateway-api.definitions.grpcRouteMatch`

- availability：`unavailable`
- source：无
- operation：`add`
- input：单个 GRPCRouteMatch map。
- output：GRPCRouteMatch YAML 字段片段；字段非法时中断，空匹配返回空内容。
- ownership：`method` 与 `headers` 的形态分派、数组清洗与子模板委托。

### Dependency: `gateway-api.definitions.grpcMethodMatch`

- availability：`unavailable`
- source：无
- operation：`add`
- input：已归一化 GRPCMethodMatch map，包含可选 `type`、`service`、`method`。
- output：不含父键的 GRPCMethodMatch YAML 字段片段；字段非法或 service/method 均为空时中断。
- ownership：类型枚举归一化、字符串长度校验与字段渲染。

### Dependency: `gateway-api.definitions.grpcMethodMatch.normalize`

- availability：`unavailable`
- source：无
- operation：`add`
- input：dict，包含字段路径 `key` 与字符串简写 `value`。
- output：GRPCMethodMatch 对象 map YAML；格式或段数不合法时中断。
- ownership：`[type] [service] [method]` 简写解析与可选 type 识别。

### Dependency: `gateway-api.definitions.grpcHeaderMatch`

- availability：`unavailable`
- source：无
- operation：`add`
- input：已归一化 GRPCHeaderMatch map，包含可选 `type` 与必填 `name`、`value`。
- output：不含父键的 GRPCHeaderMatch YAML 字段片段；字段非法时中断。
- ownership：类型归一化、header 名称与值校验、字段渲染。

### Dependency: `gateway-api.definitions.grpcHeaderMatch.normalize`

- availability：`unavailable`
- source：无
- operation：`add`
- input：dict，包含字段路径 `key` 与字符串简写 `value`。
- output：GRPCHeaderMatch 对象 map YAML；格式不合法时中断。
- ownership：`[type] <name=value>` 简写解析与 `=` 分隔。

### Dependency: `gateway-api.definitions.httpHeader`

- availability：`unavailable`
- source：无
- operation：`add`
- input：包含必填 `name` 与 `value` 的 map。
- output：HTTPHeader YAML 字段片段；名称或值非法时中断。
- ownership：Gateway API HTTPHeader 名称格式、长度与值校验、渲染。

### Dependency: `gateway-api.definitions.httpHeaderFilter`

- availability：`unavailable`
- source：无
- operation：`add`
- input：包含可选 `set`、`add`、`remove` 的 map。
- output：HTTPHeaderFilter YAML 字段片段；字段或互斥冲突非法时中断。
- ownership：`set`/`add`/`remove` 清洗、数量限制、名称互斥与渲染。

### Dependency: `gateway-api.definitions.httpHeaderFilter.normalize`

- availability：`unavailable`
- source：无
- operation：`add`
- input：dict，包含字段路径 `key`、动作 `action` 与括号内原文 `value`。
- output：HTTPHeaderFilter 对象 map YAML；动作、条目或格式非法时中断。
- ownership：`set|add|remove (...)` 简写解析与条目归一化。

### Dependency: `gateway-api.definitions.httpRequestMirrorFilter`

- availability：`unavailable`
- source：无
- operation：`add`
- input：包含必填 `backendRef`、可选 `percent` 与 `fraction` 的 map。
- output：HTTPRequestMirrorFilter YAML 字段片段；互斥或范围非法时中断。
- ownership：mirror backendRef 委托、percent/fraction 互斥与范围校验、字段渲染。

### Dependency: `gateway-api.definitions.httpRequestMirrorFilter.normalize`

- availability：`unavailable`
- source：无
- operation：`add`
- input：dict，包含字段路径 `key` 与箭头右侧字符串 `value`。
- output：HTTPRequestMirrorFilter 对象 map YAML；`#` 格式或引用格式非法时中断。
- ownership：mirror 引用与 `#percent`/`#numerator[/denominator]` 简写解析及 backendRef 归一化委托。

### Dependency: `gateway-api.definitions.grpcRouteFilter`

- availability：`unavailable`
- source：无
- operation：`add`
- input：已归一化 GRPCRouteFilter map，包含必填 `type` 与唯一对应配置字段。
- output：GRPCRouteFilter YAML 字段片段；类型、互斥或子字段非法时中断。
- ownership：`type` 枚举归一化、四字段互斥匹配、子模板委托与渲染。

### Dependency: `gateway-api.definitions.grpcRouteFilter.normalize`

- availability：`unavailable`
- source：无
- operation：`add`
- input：dict，包含字段路径 `key` 与字符串简写 `value`。
- output：GRPCRouteFilter 对象 map YAML；类型、箭头或格式非法时中断。
- ownership：过滤器简写的 `type -> ...` 拆分、类型归一化与各类型归一化委托。

### Dependency: `gateway-api.definitions.grpcBackendRef`

- availability：`unavailable`
- source：无
- operation：`add`
- input：已归一化 GRPCBackendRef map，包含 BackendRef 字段与可选 `filters` 数组。
- output：GRPCBackendRef YAML 字段片段；基础引用或过滤器非法时中断。
- ownership：基础引用委托、`filters` 清洗/上限/渲染与整体 map 输出。

### Dependency: `gateway-api.definitions.grpcBackendRef.normalize`

- availability：`unavailable`
- source：无
- operation：`add`
- input：dict，包含字段路径 `key` 与字符串简写 `value`。
- output：GRPCBackendRef 对象 map YAML；后缀、基础引用或过滤器数量非法时中断。
- ownership：剥离可选 `filters (...)` 后缀、基础引用归一化委托与内嵌 filters 解析。

### Dependency: `gateway-api.definitions.sessionPersistence`

- availability：`unavailable`
- source：无
- operation：`add`
- input：已归一化 SessionPersistence map，包含可选 `absoluteTimeout`、`type`、`cookie`、`header`。
- output：SessionPersistence YAML 字段片段；互斥、Duration 或子字段非法时中断，空对象返回空内容。
- ownership：type 枚举归一化、cookie/header 互斥与配置校验、字段渲染。

### Dependency: `gateway-api.definitions.sessionPersistence.normalize`

- availability：`unavailable`
- source：无
- operation：`add`
- input：dict，包含字段路径 `key` 与字符串简写 `value`。
- output：SessionPersistence 对象 map YAML；类型或简写格式非法时中断。
- ownership：`Cookie -> ...` 与 `Header -> ...` 简写解析、可选段和 timeout 拆分。

## 代码边界

### `templates/base/_env.tpl`

- access：`write`
- operations：在 `GATEWAY` 下新增 `GRPC_ROUTE` 常量子树（`HEADER_MATCH`、`FILTER_ARROW`、`FILTER_ACTION`、`FILTER_MIRROR`、`BACKEND_REF_FILTERS`、`HEADER_PAIR`、`SESSION_PERSISTENCE_COOKIE`、`SESSION_PERSISTENCE_HEADER`、`HEADER_NAME`、`DURATION`）。
- writable-scopes：`GATEWAY` 映射内新增 `GRPC_ROUTE` 子树，不修改既有键。

### `templates/extensions/gateway-api/Routing/_GRPCRoute.tpl`

- access：`write`
- operations：新增 `gateway-api.routing.grpcRoute` 模板。
- writable-scopes：整文件（新建）。

### `templates/extensions/gateway-api/Routing/_GRPCRouteSpec.tpl`

- access：`write`
- operations：新增 `gateway-api.routing.grpcRouteSpec` 模板。
- writable-scopes：整文件（新建）。

### `templates/extensions/gateway-api/Definitions/_GRPCRouteRule.tpl`

- access：`write`
- operations：新增 `gateway-api.definitions.grpcRouteRule` 模板。
- writable-scopes：整文件（新建）。

### `templates/extensions/gateway-api/Definitions/_GRPCRouteMatch.tpl`

- access：`write`
- operations：新增 `gateway-api.definitions.grpcRouteMatch` 模板。
- writable-scopes：整文件（新建）。

### `templates/extensions/gateway-api/Definitions/_GRPCMethodMatch.tpl`

- access：`write`
- operations：新增 `gateway-api.definitions.grpcMethodMatch` 与 `.normalize` 模板。
- writable-scopes：整文件（新建）。

### `templates/extensions/gateway-api/Definitions/_GRPCHeaderMatch.tpl`

- access：`write`
- operations：新增 `gateway-api.definitions.grpcHeaderMatch` 与 `.normalize` 模板。
- writable-scopes：整文件（新建）。

### `templates/extensions/gateway-api/Definitions/_HTTPHeader.tpl`

- access：`write`
- operations：新增 `gateway-api.definitions.httpHeader` 模板。
- writable-scopes：整文件（新建）。

### `templates/extensions/gateway-api/Definitions/_HTTPHeaderFilter.tpl`

- access：`write`
- operations：新增 `gateway-api.definitions.httpHeaderFilter` 与 `.normalize` 模板。
- writable-scopes：整文件（新建）。

### `templates/extensions/gateway-api/Definitions/_HTTPRequestMirrorFilter.tpl`

- access：`write`
- operations：新增 `gateway-api.definitions.httpRequestMirrorFilter` 与 `.normalize` 模板。
- writable-scopes：整文件（新建）。

### `templates/extensions/gateway-api/Definitions/_GRPCRouteFilter.tpl`

- access：`write`
- operations：新增 `gateway-api.definitions.grpcRouteFilter` 与 `.normalize` 模板。
- writable-scopes：整文件（新建）。

### `templates/extensions/gateway-api/Definitions/_GRPCBackendRef.tpl`

- access：`write`
- operations：新增 `gateway-api.definitions.grpcBackendRef` 与 `.normalize` 模板。
- writable-scopes：整文件（新建）。

### `templates/extensions/gateway-api/Definitions/_SessionPersistence.tpl`

- access：`write`
- operations：新增 `gateway-api.definitions.sessionPersistence` 与 `.normalize` 模板。
- writable-scopes：整文件（新建）。

## 验证设计

- 真实依赖边界：所有场景加载真实 `templates/base`、`templates/api-resources/Definitions/_ObjectMeta.tpl`、既有 Gateway API Definitions 与新增模板；不得使用 fixture 替代实现。
- 最小有效：最小 GRPCRoute（metadata 与任一 spec 字段）渲染固定 `apiVersion`、`kind`、`metadata`、`spec`，无 `status`，不要求嵌套 `spec` 键；空 spec 与缺 name 中断。
- 较完整有效：混合 `parentRefs`、enum `useDefaultGateways`、`hostnames`、含 `method`/`headers` 的 `matches`、四种 `filters` 简写与原生对象、带 `weight` 和内嵌 `filters` 的 `backendRefs`、`sessionPersistence` cookie/header 两种简写与原生对象，验证等价与归一化。
- 关键失败：各数组上限越界、类型错误、必填缺失、非法枚举/字段格式、filter 互斥与 type 不匹配、header 动作冲突、mirror `percent`/`fraction` 互斥与越界、backendRef Service 端口缺失、sessionPersistence `cookie`/`header` 互斥、Duration 非法、`Permanent` 缺少 `absoluteTimeout`。
- 正则边界：使用真实 `base.env` 覆盖新增常量的典型匹配、可选段为空、类型/动作大小写归一、尾随空段、嵌套括号的 `filters (...)` 后缀、`#percent`/`#numerator/denominator`、cookie/header 可选段、非法字符串与非法输入类型。
