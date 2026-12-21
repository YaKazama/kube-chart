# Gateway API ListenerSet 支持设计

## 技术目标

- capability：`gateway-api.listenerSet`
- artifact-type：`helm-template`
- target：`templates/extensions/gateway-api/Infrastructure/_ListenerSet.tpl`

- capability：`gateway-api.listenerSetSpec`
- artifact-type：`helm-template`
- target：`templates/extensions/gateway-api/Infrastructure/_ListenerSetSpec.tpl`

- capability：`gateway-api.parentGatewayReference`
- artifact-type：`helm-template`
- target：`templates/extensions/gateway-api/Definitions/_ParentGatewayReference.tpl`

- capability：`gateway-api.listenerEntry`
- artifact-type：`helm-template`
- target：`templates/extensions/gateway-api/Definitions/_ListenerEntry.tpl`

## 设计决策

### Decision: ListenerSet 顶层资源与状态排除

- requirements：`ListenerSet 资源渲染`
- choice：固定输出 `gateway.networking.k8s.io/v1` 与 `ListenerSet`；设置 `_kind`/`_rkind` 为 `ListenerSet` 并移除 `_pkind`，透传上下文委托 `definitions.objectMeta` 与 `gateway-api.infrastructure.listenerSetSpec`，不读取或输出 `status`。
- rationale：沿用 Gateway 顶层模板契约与资源身份规则；ListenerSet 为命名空间级资源。

### Decision: ListenerSetSpec 集合约束与顺序

- requirements：`ListenerSetSpec 字段渲染`、`parentRef 抽象简写`、`原生格式约束`
- choice：按 `parentRef`、`listeners` 顺序渲染；`parentRef` 接受原生对象或抽象简写，`listeners` 只接受 1～64 项对象数组并保持输入顺序，渲染后按转小写的 `name` 在 ListenerSet 内判重。
- rationale：官方字段顺序与 MinItems/MaxItems 及 ListenerEntry.name 的 ListenerSet 内唯一约束。

### Decision: parentRef 抽象简写复用既有正则

- requirements：`parentRef 抽象简写`、`原生格式约束`
- choice：新增 `gateway-api.definitions.parentGatewayReference.normalize`，复用 `GATEWAY.PARENT_REFERENCE` 捕获 `<name>[@namespace][/kind][/group]`，拒绝 `:port` 与 `#sectionName` 段，保留显式空 group。
- rationale：复用既有正则常量与 parentReference.normalize 模式，避免新增或复制表达式。

### Decision: ParentGatewayReference 独立实现

- requirements：`ParentGatewayReference 字段渲染`
- choice：按 `group`、`kind`、`name`、`namespace` 顺序独立校验与渲染；`group`、`namespace` 小写归一化，保留 `group` 显式空字符串，不接受字符串简写与 `sectionName`/`port`。
- rationale：官方 ParentGatewayReference 字段顺序与字段集合不同于既有 ParentReference，无法复用。

### Decision: ListenerEntry 复用 Listener 字段行为

- requirements：`ListenerEntry 字段渲染`、`原生格式约束`
- choice：`gateway-api.definitions.listenerEntry` 以同一对象 map 调用 `gateway-api.definitions.listener`，校验其 YAML 输出后原样返回，不复制字段校验逻辑。
- rationale：官方 ListenerEntry 与 Listener 的字段集合、顺序及校验一致；唯一性约束由 ListenerSetSpec 承担。

### Decision: 原生格式与失败中断

- requirements：`原生格式约束`
- choice：新增模板直接处理的对象字段只接受原生 map，拒绝字符串简写（`parentRef` 额外接受抽象简写）；对应数组只接受对象元素，拒绝字符串简写、`null`、空白字符串与空对象；必填、类型、格式或数量非法时通过 `fail` 中断。
- rationale：用户约束只接受原生格式并为 parentRef 提供抽象简写；工程规则要求尽早报错且不输出非法内容。

### Decision: 模板目录与命名归属

- requirements：`ListenerSet 资源渲染`、`ListenerSetSpec 字段渲染`、`ParentGatewayReference 字段渲染`、`ListenerEntry 字段渲染`
- choice：ListenerSet 与 ListenerSetSpec 归入 `extensions/gateway-api/Infrastructure/`；ListenerEntry 与 ParentGatewayReference 归入 `extensions/gateway-api/Definitions/`；沿用 `gateway-api.<分组>.<能力>` 命名。
- rationale：遵循 `openspec/rules/helm-layout/extensions/gateway-api.md` 及官方文档的资源与定义划分。

## 依赖契约

### Dependency: `definitions.objectMeta`

- availability：`existing`
- source：`templates/api-resources/Definitions/_ObjectMeta.tpl`
- operation：`consume`
- 契约引用：该模板整体契约；调用前设置 `_kind`/`_rkind` 为 `ListenerSet` 并移除 `_pkind`，ListenerSet 为命名空间级资源，输出 `namespace`。

### Dependency: `gateway-api.definitions.listener`

- availability：`existing`
- source：`templates/extensions/gateway-api/Definitions/_Listener.tpl`
- operation：`consume`
- 契约引用：该模板整体契约；输入 ListenerEntry 对象 map 与 Listener 字段集合一致，输出不含父键的 YAML 字段片段并保持官方字段顺序。

### Dependency: `base.env`

- availability：`existing`
- source：`templates/base/_env.tpl`
- operation：`consume`
- 契约引用：该模板整体契约；读取 `GATEWAY.SECTION_NAME`、`GATEWAY.KIND`、`GATEWAY.NAMESPACE` 与 `GATEWAY.PARENT_REFERENCE` 常量键，不新增常量。

### Dependency: `base.get`

- availability：`existing`
- source：`templates/base/_get.tpl`
- operation：`consume`
- 契约引用：`openspec/references/core-capabilities.md` 的 `base.get` 契约；必填字段传 `required=true`，可选字段默认读取。

### Dependency: `base.string.normalize`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- 契约引用：`openspec/references/core-capabilities.md` 的 YAML 标量归一化；用于字符串字段去除引号语义与后续 trim。

### Dependency: `base.field`

- availability：`existing`
- source：`templates/base/_field.tpl`
- operation：`consume`
- 契约引用：`openspec/references/core-capabilities.md` 的 `base.field` 契约；按字段类型选择 `base.rawString`、`base.map` 或 `base.slice`。

### Dependency: `base.rawString`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- 契约引用：该模板整体契约；作为 `base.field` 渲染模板输出字符串键值。

### Dependency: `base.map`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- 契约引用：该模板整体契约；作为 `base.field` 渲染模板输出 map 字段。

### Dependency: `base.slice`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- 契约引用：该模板整体契约；作为 `base.field` 渲染模板输出 list 字段。

### Dependency: `base.isFromYamlError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- 契约引用：`openspec/references/core-capabilities.md` 的 YAML 解析保护；对所有子模板 YAML 输出执行解析错误保护。

### Dependency: `base.isFromYamlArrayError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- 契约引用：`openspec/references/core-capabilities.md` 的 YAML 解析保护；对 `listeners` 数组执行 `fromYamlArray` 解析错误保护。

### Dependency: `gateway-api.definitions.parentGatewayReference`

- availability：`unavailable`
- source：无
- operation：`add`
- input：原生 ParentGatewayReference 对象 map，包含必填 `name` 与可选 `group`、`kind`、`namespace`；字符串简写由 `gateway-api.definitions.parentGatewayReference.normalize` 归一化。
- output：不含父键的 YAML 字段片段；字段缺失、类型、长度或格式非法时中断。
- ownership：本 change 负责其字段校验、归一化与官方字段顺序渲染；不依赖其他结构模板。

### Dependency: `gateway-api.definitions.parentGatewayReference.normalize`

- availability：`unavailable`
- source：无
- operation：`add`
- input：dict，包含字段路径 `key` 与字符串简写 `value`。
- output：ParentGatewayReference 对象 map 的 YAML 字符串；格式不匹配、含 `:port`/`#sectionName` 段或 `/` 后缺少 kind 时中断。
- ownership：本 change 负责抽象简写 `<name>[@namespace][/kind][/group]` 解析、拒绝 `:port`/`#sectionName` 段与保留显式空 group；字段校验与渲染由 `gateway-api.definitions.parentGatewayReference` 负责。

### Dependency: `gateway-api.definitions.listenerEntry`

- availability：`unavailable`
- source：无
- operation：`add`
- input：原生 ListenerEntry 对象 map。
- output：不含父键的 YAML 字段片段；子模板输出解析失败、为空或字段非法时中断。
- ownership：本 change 负责暴露 ListenerEntry 模板并复用 `gateway-api.definitions.listener` 的字段行为，不重复实现字段校验。

### Dependency: `gateway-api.infrastructure.listenerSetSpec`

- availability：`unavailable`
- source：无
- operation：`add`
- input：上下文 map，ListenerSetSpec 字段与 ObjectMeta 字段同层，可包含 `parentRef`、`listeners`；`parentRef` 可为原生对象或抽象简写字符串。
- output：ListenerSetSpec YAML 字段片段；必填、类型、抽象简写、数量、唯一性非法或子模板输出非法时中断。
- ownership：本 change 负责 `parentRef` 原生对象/抽象简写分支、`listeners` 字段边界、数量及唯一性校验，并委托两个 Definitions 模板渲染。

### Dependency: `gateway-api.infrastructure.listenerSet`

- availability：`unavailable`
- source：无
- operation：`add`
- input：可写 map 上下文，包含 ObjectMeta 字段与 ListenerSetSpec 字段。
- output：包含 `apiVersion`、`kind`、`metadata` 与 `spec` 的 ListenerSet YAML 字符串；metadata/spec 解析失败或为空、子模板非法时中断。
- ownership：本 change 负责固定资源身份、字段顺序与状态排除；metadata 与 spec 内容由下游模板收口。

## 代码边界

### `templates/extensions/gateway-api/Definitions/_ParentGatewayReference.tpl`

- access：`write`
- operations：`add` `gateway-api.definitions.parentGatewayReference`、`gateway-api.definitions.parentGatewayReference.normalize`
- writable-scopes：整文件（新建）

### `templates/extensions/gateway-api/Definitions/_ListenerEntry.tpl`

- access：`write`
- operations：`add` `gateway-api.definitions.listenerEntry`
- writable-scopes：整文件（新建）

### `templates/extensions/gateway-api/Infrastructure/_ListenerSetSpec.tpl`

- access：`write`
- operations：`add` `gateway-api.infrastructure.listenerSetSpec`
- writable-scopes：整文件（新建）

### `templates/extensions/gateway-api/Infrastructure/_ListenerSet.tpl`

- access：`write`
- operations：`add` `gateway-api.infrastructure.listenerSet`
- writable-scopes：整文件（新建）

## 验证设计

- 真实依赖：全部复用本 Chart 现有 `definitions.objectMeta`、`gateway-api.definitions.listener` 及正式依赖链模板；仅在 `/tmp/sd-kube-chart/gateway-api-listener-set` 的最小 application Chart 中装载本 library Chart 与 values，不创建模板替身。
- 最小有效场景：使用 `helm template` 渲染最小 ListenerSet（合法 metadata、`parentRef` 为 `edge` 抽象简写与单个 HTTP listener），断言字段顺序为 `apiVersion`、`kind`、`metadata`、`spec`，不补全默认值且不含 `status`，覆盖全部四个顶层与定义模板的最小路径。
- 较完整有效场景：渲染包含 `group: ""`、`kind`、`namespace` 的 `parentRef` 原生对象与抽象简写（完整段 `edge@infra/Gateway/gateway.networking.k8s.io`、省略可选段 `edge`、`/Kind/` 与 `//` 显式空组）与含 `hostname`、HTTPS `tls`（`mode`、`certificateRefs`、`options`）、`allowedRoutes`（`namespaces`、`kinds`）、`filters` 的 listener，并验证 1 项与 64 项 `listeners` 边界、字符串归一化与嵌套约束。
- 关键失败场景：覆盖 `parentRef` 缺失、抽象简写不匹配（空白、含 `:port`/`#sectionName` 段、`/` 后缺少 kind）与非法输入类型、`listeners` 缺失/0 项/65 项/名称重复/非对象元素、ParentGatewayReference 各字段非法、HTTPS/TLS 缺少 `tls`、HTTP/TCP/UDP 提供 `tls`、非 HTTP/HTTPS 提供 `filters` 及嵌套数组上限越界；断言非零退出且错误指向对应字段。
