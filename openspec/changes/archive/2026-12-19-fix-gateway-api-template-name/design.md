# Gateway API 模板命名设计

## 技术目标

- capability：`gateway-api-template-name`
- artifact-type：`Helm 命名模板、示例与规则文档`
- target：`gateway-api.routing.tcpRoute`

## 设计决策

### Decision: 路由模板归入 Routing 并重命名

- requirements：`分组目录与模板命名`
- choice：将 `_TCPRoute.tpl`、`_TCPRouteSpec.tpl`、`_UDPRoute.tpl`、`_UDPRouteSpec.tpl` 迁入 `templates/extensions/gateway-api/Routing/`，模板定义与失败前缀改为 `gateway-api.routing.*`。
- rationale：用户确认路由类统一归入 `Routing`，命名从 `gateway-api` 开始并包含分组段。

### Decision: Definitions 模板重命名

- requirements：`分组目录与模板命名`
- choice：`_BackendRef.tpl`、`_ParentReference.tpl` 保留在 `templates/extensions/gateway-api/Definitions/`，模板定义与失败前缀分别改为 `gateway-api.definitions.backendRef`、`gateway-api.definitions.parentReference`。
- rationale：两者被多个顶级资源复用，无单一顶级资源分类，按确认保留在 `Definitions`。

### Decision: 调用方与示例同步

- requirements：`模板调用与失败前缀同步`
- choice：同步更新四个路由模板内部 `include`、注释示例、`examples/TCPRoute.yaml` 与 `examples/UDPRoute.yaml` 的调用名；保持 values 输入与渲染字段输出不变。
- rationale：模板名属于公开调用契约，允许破坏性重命名但必须保持渲染行为一致。

### Decision: Gateway API 分组规则落点

- requirements：`Gateway API 分组规则`
- choice：在 `openspec/rules/helm-layout.md` 的目录专项规则 `openspec/rules/helm-layout/extensions/gateway-api.md` 记录 Gateway API 命名起点、分组目录与官方 10 个 v1 顶级资源映射。
- rationale：`helm-layout.md` 仅保留通用分层与命名规则，项目专项规则归入目录专项文件，避免重复。

## 依赖契约

### Dependency: `definitions.objectMeta`

- availability：`existing`
- source：`templates/api-resources/Definitions/_ObjectMeta.tpl`
- operation：`consume`
- input：可写 map 上下文，包含 `_kind`、`_rkind`、`_pkind` 与对象元数据字段
- output：metadata 下的 ObjectMeta YAML 字段片段；名称缺失、类型非法或解析错误时中断
- ownership：元数据字段与名称、标签、注解、命名空间由依赖层负责；路由模板只负责设置资源身份并嵌入输出

### Dependency: `extensions.gateway-api.definitions.backendRef`

- availability：`existing`
- source：`templates/extensions/gateway-api/Definitions/_BackendRef.tpl`
- operation：`rename`
- input：`dict "ref" <BackendRef 对象或字符串简写>`
- output：单个 BackendRef YAML 字段片段；格式、必填端口、权重或字段类型非法时中断；重命名后名称与失败前缀为 `gateway-api.definitions.backendRef`
- ownership：定义层拥有解析与校验；路由 Spec 模板以新名称调用

### Dependency: `extensions.gateway-api.definitions.parentReference`

- availability：`existing`
- source：`templates/extensions/gateway-api/Definitions/_ParentReference.tpl`
- operation：`rename`
- input：`dict "ref" <ParentReference 对象或字符串简写>`
- output：单个 ParentReference YAML 字段片段；格式、字段类型或取值非法时中断；重命名后名称与失败前缀为 `gateway-api.definitions.parentReference`
- ownership：定义层拥有解析与校验；路由 Spec 模板以新名称调用

### Dependency: `extensions.gateway-api.tcpRouteSpec`

- availability：`existing`
- source：`templates/extensions/gateway-api/_TCPRouteSpec.tpl`
- operation：`rename`
- input：资源上下文 map，包含 `spec`
- output：不含 `spec` 键的 TCPRouteSpec YAML 字段片段；重命名后名称与失败前缀为 `gateway-api.routing.tcpRouteSpec`
- ownership：Spec 模板拥有字段解析、归一化与渲染；顶层模板负责嵌入 `spec`

### Dependency: `extensions.gateway-api.udpRouteSpec`

- availability：`existing`
- source：`templates/extensions/gateway-api/_UDPRouteSpec.tpl`
- operation：`rename`
- input：资源上下文 map，包含 `spec`
- output：不含 `spec` 键的 UDPRouteSpec YAML 字段片段；重命名后名称与失败前缀为 `gateway-api.routing.udpRouteSpec`
- ownership：Spec 模板拥有字段解析、归一化与渲染；顶层模板负责嵌入 `spec`

### Dependency: `base.env`

- availability：`existing`
- source：`templates/base/_env.tpl`
- operation：`consume`
- input：任意占位值，不读取内容
- output：可由 `fromYaml` 解析的常量 Map
- ownership：`base.env` 拥有常量声明；路由模板只读取既有常量键

### Dependency: `base.get`

- availability：`existing`
- source：`templates/base/_get.tpl`
- operation：`consume`
- contract：`openspec/references/core-capabilities.md` 的 `base.get` 调用契约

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

### `templates/extensions/gateway-api/Routing/_TCPRoute.tpl`

- access：`write`
- operations：由 `templates/extensions/gateway-api/_TCPRoute.tpl` 迁入并重命名模板定义、失败前缀与注释示例为 `gateway-api.routing.tcpRoute`
- writable-scopes：整文件（新建）

### `templates/extensions/gateway-api/Routing/_TCPRouteSpec.tpl`

- access：`write`
- operations：由 `templates/extensions/gateway-api/_TCPRouteSpec.tpl` 迁入并重命名模板定义、失败前缀与注释示例为 `gateway-api.routing.tcpRouteSpec`，同步更新 `backendRef` 与 `parentReference` 调用名
- writable-scopes：整文件（新建）

### `templates/extensions/gateway-api/Routing/_UDPRoute.tpl`

- access：`write`
- operations：由 `templates/extensions/gateway-api/_UDPRoute.tpl` 迁入并重命名模板定义、失败前缀与注释示例为 `gateway-api.routing.udpRoute`
- writable-scopes：整文件（新建）

### `templates/extensions/gateway-api/Routing/_UDPRouteSpec.tpl`

- access：`write`
- operations：由 `templates/extensions/gateway-api/_UDPRouteSpec.tpl` 迁入并重命名模板定义、失败前缀与注释示例为 `gateway-api.routing.udpRouteSpec`，同步更新 `backendRef` 与 `parentReference` 调用名
- writable-scopes：整文件（新建）

### `templates/extensions/gateway-api/_TCPRoute.tpl`

- access：`write`
- operations：移除已迁至 `Routing/_TCPRoute.tpl` 的旧文件
- writable-scopes：整文件（移除）

### `templates/extensions/gateway-api/_TCPRouteSpec.tpl`

- access：`write`
- operations：移除已迁至 `Routing/_TCPRouteSpec.tpl` 的旧文件
- writable-scopes：整文件（移除）

### `templates/extensions/gateway-api/_UDPRoute.tpl`

- access：`write`
- operations：移除已迁至 `Routing/_UDPRoute.tpl` 的旧文件
- writable-scopes：整文件（移除）

### `templates/extensions/gateway-api/_UDPRouteSpec.tpl`

- access：`write`
- operations：移除已迁至 `Routing/_UDPRouteSpec.tpl` 的旧文件
- writable-scopes：整文件（移除）

### `templates/extensions/gateway-api/Definitions/_BackendRef.tpl`

- access：`write`
- operations：重命名模板定义与失败前缀为 `gateway-api.definitions.backendRef`，更新注释示例
- writable-scopes：整文件内 `gateway-api.definitions.backendRef` 相关定义、失败前缀与注释

### `templates/extensions/gateway-api/Definitions/_ParentReference.tpl`

- access：`write`
- operations：重命名模板定义与失败前缀为 `gateway-api.definitions.parentReference`，更新注释示例
- writable-scopes：整文件内 `gateway-api.definitions.parentReference` 相关定义、失败前缀与注释

### `examples/TCPRoute.yaml`

- access：`write`
- operations：将模板调用说明更新为 `gateway-api.routing.tcpRoute`
- writable-scopes：文件头模板调用说明

### `examples/UDPRoute.yaml`

- access：`write`
- operations：将模板调用说明更新为 `gateway-api.routing.udpRoute`
- writable-scopes：文件头模板调用说明

### `openspec/rules/helm-layout/extensions/gateway-api.md`

- access：`write`
- operations：新增 Gateway API 模板命名与分组规则，包括命名起点、分组目录、官方 10 个 v1 顶级资源映射与 `Definitions` 共用结构归属
- writable-scopes：整文件（新建）

## 验证设计

- 最小有效与示例场景：在 `/tmp/sd-kube-chart/fix-gateway-api-template-name/` 构造最小 application Chart，以本地路径引用工作区 `kube-chart`；使用新模板名 `gateway-api.routing.tcpRoute`、`gateway-api.routing.udpRoute` 渲染 `examples/TCPRoute.yaml` 与 `examples/UDPRoute.yaml` 的字符串简写与原生数组示例，预期输出与改动前基线的资源内容一致，包含字段顺序、metadata 与 spec 归一化结果。fixture 仅提供父 Chart、入口模板与 values，模板均使用真实源码。
- 命名与引用场景：检查 `templates/extensions/gateway-api` 下模板目录与 `define` 名称：路由模板位于 `Routing/` 且名称为 `gateway-api.routing.*`，`Definitions/` 下模板名称为 `gateway-api.definitions.*`；旧名称与 `extensions.gateway-api.*` 引用在模板和示例中不存在；旧模板名调用应因未定义而失败。
- 失败与调用方场景：通过新模板名渲染非法 `rules`、`parentRefs`、`backendRefs` 等输入，预期失败退出非零且失败前缀使用新模板名（如 `[gateway-api.routing.tcpRouteSpec]`、`[gateway-api.definitions.backendRef]`）。
- 规则文档场景：检查 `openspec/rules/helm-layout.md` 经 `openspec/rules/helm-layout/extensions.md` 路由至 `openspec/rules/helm-layout/extensions/gateway-api.md`，包含 `gateway-api` 命名起点、仅适用于 `gateway-api` 项目、分组目录及官方 10 个 v1 顶级资源映射，且其他 extensions 项目规则未被改动。
