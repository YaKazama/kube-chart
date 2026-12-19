# Gateway API TLSRoute 设计

## 技术目标

- capability：`gateway-tls-route`
- artifact-type：`Helm 命名模板与示例`
- target：`gateway-api.routing.tlsRoute`

## 设计决策

### Decision: TLSRoute 资源身份与委托

- requirements：`TLSRoute 资源渲染`
- choice：固定输出 `gateway.networking.k8s.io/v1` 与 `TLSRoute`，设置 `_kind`/`_rkind` 并移除 `_pkind`；`metadata` 委托 `definitions.objectMeta`，`spec` 委托 `gateway-api.routing.tlsRouteSpec`，空输出或无效 YAML 时中断渲染。
- rationale：与 TCPRoute、UDPRoute 基线保持一致，复用既有元数据与 spec 分层能力。

### Decision: TLSRouteSpec 字段与归一化

- requirements：`TLSRouteSpec 字段`
- choice：`parentRefs` 委托 `gateway-api.definitions.parentReference` 并校验同父选择组合，`useDefaultGateways` 归一化为 `All|None`，`hostnames` 归一化并按 `GATEWAY.HOSTNAME` 校验、拒绝 IP，`rules` 接受字符串或单元素对象数组，`name` 转小写，`backendRefs` 委托 `gateway-api.definitions.backendRef`。
- rationale：字段语义与失败边界遵循 Gateway API v1.7 TLSRoute，其他字段与 TCPRoute、UDPRoute 基线一致。

### Decision: 规则简写常量

- requirements：`TLSRoute 规则简写`
- choice：在 `base.env` 的 `GATEWAY` 下新增 `TLS_ROUTE.RULE`，作为全量锚定、大小写不敏感的规则简写表达式；规则名归一化与后端解析分别由 `name` 校验和 `gateway-api.definitions.backendRef` 承担。
- rationale：与既有 TCPRoute、UDPRoute 规则简写模式保持一致，避免改动既有模板与常量。

### Decision: 主机名校验

- requirements：`TLSRouteSpec 字段`
- choice：在 `base.env` 的 `GATEWAY` 下新增 `HOSTNAME` 常量；`tlsRouteSpec` 对 `hostnames` 逐项去除首尾空白并转小写，按该常量校验 DNS 主机名及单个通配符首标签，并拒绝 IPv4 地址。
- rationale：集中维护 Gateway API 值格式，保持与官方 Hostname 约束及现有常量归属一致。

### Decision: 示例文件

- requirements：`TLSRoute 示例`
- choice：新增 `examples/TLSRoute.yaml`，沿用 `examples/TCPRoute.yaml`、`examples/UDPRoute.yaml` 的结构说明并提供字符串简写与原生数组两份等价的可复制示例。
- rationale：与既有 Route 示例对等，便于用户对照并满足稳定样例约定。

## 依赖契约

### Dependency: `definitions.objectMeta`

- availability：`existing`
- source：`templates/api-resources/Definitions/_ObjectMeta.tpl`
- operation：`consume`
- input：可写 map 上下文，包含 `_kind`、`_rkind`、`_pkind` 与对象元数据字段
- output：metadata 下的 ObjectMeta YAML 字段片段；名称缺失、类型非法或解析错误时中断
- ownership：元数据字段选择、名称、标签、注解与命名空间由依赖层负责；本层负责设置 `TLSRoute` 身份并嵌入输出

### Dependency: `gateway-api.definitions.parentReference`

- availability：`existing`
- source：`templates/extensions/gateway-api/Definitions/_ParentReference.tpl`
- operation：`consume`
- input：`dict "ref" <ParentReference 对象或字符串简写>`
- output：单个 ParentReference YAML 字段片段；格式、字段类型或取值非法时中断
- ownership：引用字段解析与校验由依赖层负责；本层负责数组数量、同一父资源选择组合、重复选择器与顺序

### Dependency: `gateway-api.definitions.backendRef`

- availability：`existing`
- source：`templates/extensions/gateway-api/Definitions/_BackendRef.tpl`
- operation：`consume`
- input：`dict "ref" <BackendRef 对象或字符串简写>`
- output：单个 BackendRef YAML 字段片段；格式、必填端口、权重或字段类型非法时中断
- ownership：后端字段解析与校验由依赖层负责；本层负责 1～16 项数量与数组写法元素对象门禁

### Dependency: `gateway-api.routing.tlsRouteSpec`

- availability：`unavailable`
- source：无
- operation：`add`
- input：资源上下文 map，包含 `spec`
- output：不含 `spec` 键的 TLSRouteSpec YAML 字段片段；非法输入中断
- ownership：本层实现并拥有 spec 字段解析、归一化与渲染；顶层模板只负责嵌入 `spec`

### Dependency: `base.env`

- availability：`existing`
- source：`templates/base/_env.tpl`
- operation：`update`
- input：任意占位值，不读取内容
- output：可由 `fromYaml` 解析的常量 Map，新增 `GATEWAY.TLS_ROUTE.RULE` 与 `GATEWAY.HOSTNAME` 并保留现有常量
- ownership：`base.env` 拥有常量声明；业务模板只读取 `GATEWAY.TLS_ROUTE.RULE` 与 `GATEWAY.HOSTNAME`，不复制正则

### Dependency: `base.get`

- availability：`existing`
- source：`templates/base/_get.tpl`
- operation：`consume`
- contract：`openspec/references/core-capabilities.md` 的 `base.get` 调用契约；`spec`、`hostnames`、`rules`、`backendRefs` 使用必填模式

### Dependency: `base.field`

- availability：`existing`
- source：`templates/base/_field.tpl`
- operation：`consume`
- contract：`openspec/references/core-capabilities.md` 的 `base.field` 调用契约

### Dependency: `base.map`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- contract：`templates/base/_types.tpl` 的 `base.map` 契约注释

### Dependency: `base.slice`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- contract：`templates/base/_types.tpl` 的 `base.slice` 契约注释

### Dependency: `base.string`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- contract：`templates/base/_types.tpl` 的 `base.string` 契约注释

### Dependency: `base.string.normalize`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- contract：`templates/base/_convert.tpl` 的 `base.string.normalize` 契约注释

### Dependency: `base.string.enum`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- contract：`templates/base/_convert.tpl` 的 `base.string.enum` 契约注释

### Dependency: `base.namespace`

- availability：`existing`
- source：`templates/base/_k8s.tpl`
- operation：`consume`
- contract：`templates/base/_k8s.tpl` 的 `base.namespace` 契约注释

### Dependency: `base.isFromYamlError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- contract：`openspec/references/core-capabilities.md` 的 YAML 解析保护契约

### Dependency: `base.isFromYamlArrayError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- contract：`openspec/references/core-capabilities.md` 的 YAML 解析保护契约

## 代码边界

### `templates/base/_env.tpl`

- access：`write`
- operations：在 `GATEWAY` 下新增 `TLS_ROUTE.RULE` 与 `HOSTNAME` 常量，不修改 `UDP_ROUTE`、`TCP_ROUTE` 与其余常量
- writable-scopes：`GATEWAY.TLS_ROUTE`、`GATEWAY.HOSTNAME`

### `templates/extensions/gateway-api/Routing/_TLSRoute.tpl`

- access：`write`
- operations：新建 `gateway-api.routing.tlsRoute` 模板
- writable-scopes：整文件（新建）

### `templates/extensions/gateway-api/Routing/_TLSRouteSpec.tpl`

- access：`write`
- operations：新建 `gateway-api.routing.tlsRouteSpec` 模板
- writable-scopes：整文件（新建）

### `examples/TLSRoute.yaml`

- access：`write`
- operations：新建与 TCPRoute、UDPRoute 对等的 TLSRoute values 与调用示例
- writable-scopes：整文件（新建）

### `templates/extensions/gateway-api/Routing/_TCPRoute.tpl`

- access：`read`
- operations：对照顶层模板的资源身份与 metadata/spec 委托边界

### `templates/extensions/gateway-api/Routing/_TCPRouteSpec.tpl`

- access：`read`
- operations：对照 TCPRouteSpec 的字段顺序、规则简写与校验行为

### `templates/extensions/gateway-api/Routing/_UDPRoute.tpl`

- access：`read`
- operations：对照顶层模板的资源身份与 metadata/spec 委托边界

### `templates/extensions/gateway-api/Routing/_UDPRouteSpec.tpl`

- access：`read`
- operations：对照 UDPRouteSpec 的字段顺序、规则简写与校验行为

### `examples/TCPRoute.yaml`

- access：`read`
- operations：对照示例结构说明与两份可复制示例的组织方式

### `examples/UDPRoute.yaml`

- access：`read`
- operations：对照示例结构说明与两份可复制示例的组织方式

## 验证设计

- 最小有效场景：在 `/tmp/sd-kube-chart/gateway-tls-route/` 构造最小 application Chart，以本地路径引用真实 `kube-chart` 依赖，渲染仅含名称、最小 `hostnames` 与最小 `spec.rules` 的 TLSRoute；验证 `apiVersion`、`kind`、`metadata`、`spec` 顺序，`hostnames`、`rules` 默认省略字段与无 `status` 输出。fixture 仅提供父 Chart、入口模板与 values，所有模板与基础能力均使用真实源码。
- 较完整有效场景：渲染 `examples/TLSRoute.yaml` 的字符串简写与原生数组示例及扩展输入（多父引用字符串/对象混写、`useDefaultGateways` 混合大小写、主机名大小写与首尾空白及通配符、规则名首尾空白与大小写、多后端权重）；验证两份示例输出等价，父引用顺序与同父组合、主机名小写归一化、规则名小写归一化、`All|None` 官方拼写和 backendRefs 数量/权重结果。
- 主机名与失败场景：通过真实 `base.env` 与 `gateway-api.routing.tlsRouteSpec` 验证 `hostnames` 缺失、`null`、空数组、非数组、元素非字符串、空或仅空白、超 253 字符、IP 地址、非法通配符位置、含端口、超 1024 项；同时覆盖 `rules` 缺失/为空/非单条、`backendRefs` 缺失/数量越界/数组元素非对象/引用非法、同名父资源选择组合不一致或重复、`parentRefs` 超 32 或非数组、`useDefaultGateways` 非法枚举、规则名非法，以及顶层 metadata/spec 缺失或无效 YAML。每项以对应模板前缀或校验信息失败并退出非零。
- 规则简写常量与回归场景：通过真实 `templates/base/_env.tpl` 的 `GATEWAY.TLS_ROUTE.RULE` 验证典型匹配、边界匹配、可选捕获为空、不匹配与非法输入类型；并以 `examples/TCPRoute.yaml` 和 `examples/UDPRoute.yaml` 用 `helm template` 渲染 TCPRoute、UDPRoute 基线，确认输出与改动前一致且既有 TCPRoute、UDPRoute 模板无版本控制差异。
