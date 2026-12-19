# 修复 gateway-api 模板 spec 取值与数组限制设计

## 技术目标

- capability：`gateway-api.routing`
- artifact-type：`helm-templates`
- target：`templates/extensions/gateway-api`

## 设计决策

### Decision: Route 扁平透传上下文并传递 Spec 模板

- requirements：`Route 扁平透传上下文并传递 Spec 模板`
- choice：三个 Route 模板将调用上下文直接作为 `.` 委托对应 Spec 模板，不解析或校验 `spec` 键；Spec 模板直接从 `.` 读取字段。
- rationale：沿用 Route 模板既有透传行为，Spec 字段与 metadata 字段同层扁平输入。

### Decision: Spec 模板直接读取 `.`

- requirements：`Route 扁平透传上下文并传递 Spec 模板`
- choice：三个 Spec 模板删除 `spec` 键提取，字段读取与失败字段路径均以传入上下文为根，失败路径去掉 `spec.` 前缀。
- rationale：与 `apps.deploymentSpec` 的直读方式一致，Spec 模板输入与失败路径一致。

### Decision: 简写归一化由 Spec 父模板经 Definitions 辅助模板完成

- requirements：`引用简写归一化与对象输入边界`
- choice：新增 `gateway-api.definitions.parentReference.normalize` 与 `gateway-api.definitions.backendRef.normalize` 输出对象 map；Spec 模板调用辅助模板后，将对象 map 直接传给仅接收对象 map 的渲染定义。
- rationale：沿用 `definitions.endpointSubset.normalize` 模式，避免三个 Spec 模板重复正则解析逻辑。

### Decision: 数组按归一化→去空→去重→上限处理

- requirements：`数组字段去空、去重与数量上限`
- choice：数组元素逐项归一化或渲染后跳过空项，使用 Helm `mustCompact`、`mustUniq`、`mustWithout` 去空去重并保留首次出现，再统计清洗后数量校验上下限；`rules` 直接校验单元素上限。
- rationale：沿用 `discovery.endpointSlice`、`networking.serviceCIDRSpec`、`definitions.ingressTLS` 的既有数组模式。

### Decision: parentRefs 重复选择器去重并保留不一致使用失败

- requirements：`数组字段去空、去重与数量上限`
- choice：按默认 `group`、`kind`、`namespace` 与 `sectionName`/`port` 选择值计算父资源身份与选择器；重复选择器跳过并保留首次渲染项，同一父资源 `sectionName`/`port` 字段使用组合不一致时中断。
- rationale：满足重复父引用归一化去重要求，同时保留不一致选择字段组合的失败边界。

### Decision: rules 保持单规则契约

- requirements：`数组字段去空、去重与数量上限`
- choice：`rules` 只接受字符串简写或恰好含一个规则对象的数组，归一化后固定输出单条规则，空数组、多项数组或非对象元素中断。
- rationale：Gateway API v1.7 规定 `rules` 为 MinItems 1、MaxItems 1，保持现有输入契约。

## 依赖契约

### Dependency: `base.get`

- availability：existing
- source：`templates/base/_get.tpl`
- operation：consume
- 契约：`openspec/references/core-capabilities.md` 的 `base.get`；本次从 Route 与 Spec 上下文读取字段。

### Dependency: `base.field`

- availability：existing
- source：`templates/base/_field.tpl`
- operation：consume
- 契约：`openspec/references/core-capabilities.md` 的 `base.field`；本次渲染 spec 与各字段。

### Dependency: `base.map`

- availability：existing
- source：`templates/base/_types.tpl`
- operation：consume
- 契约：`openspec/references/core-capabilities.md` 的 `base.field` 与 `base.map` 渲染门禁；本次渲染 spec map。

### Dependency: `base.slice`

- availability：existing
- source：`templates/base/_types.tpl`
- operation：consume
- 契约：`openspec/references/core-capabilities.md` 的 `base.field` 与 `base.slice` 渲染门禁；本次渲染数组字段。

### Dependency: `base.string.normalize`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- 契约：`openspec/references/core-capabilities.md` 的字符串字段归一化约定；本次用于引用字段与枚举输入。

### Dependency: `base.string.enum`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- 契约：`openspec/references/core-capabilities.md` 与 `openspec/rules/helm-templates.md` 的枚举归一化约定；本次用于 `useDefaultGateways`。

### Dependency: `base.scalar.int`

- availability：existing
- source：`templates/base/_scalar.tpl`
- operation：consume
- 契约：`openspec/references/core-capabilities.md` 的 YAML 标量归一化；本次用于引用端口与权重取值。

### Dependency: `base.port`

- availability：existing
- source：`templates/base/_validate.tpl`
- operation：consume
- 契约：`openspec/references/core-capabilities.md` 与模板契约注释；本次校验引用端口 1～65535。

### Dependency: `base.int.range`

- availability：existing
- source：`templates/base/_validate.tpl`
- operation：consume
- 契约：`openspec/references/core-capabilities.md` 与模板契约注释；本次校验 BackendRef 权重范围。

### Dependency: `base.namespace`

- availability：existing
- source：`templates/base/_k8s.tpl`
- operation：consume
- 契约：`openspec/references/core-capabilities.md` 的 Kubernetes 共用入口；本次解析 Route 默认命名空间。

### Dependency: `base.env`

- availability：existing
- source：`templates/base/_env.tpl`
- operation：consume
- 契约：`openspec/rules/helm-regex.md`；本次读取 `GATEWAY.PARENT_REFERENCE`、`GATEWAY.BACKEND_REF`、`GATEWAY.*.RULE`、`GATEWAY.SECTION_NAME`、`GATEWAY.HOSTNAME`、`NET.IPV4` 与 `SPLIT.COMMA`。

### Dependency: `base.isFromYamlError`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- 契约：`openspec/references/core-capabilities.md` 的 YAML 解析保护；本次保护 map 恢复结果。

### Dependency: `base.isFromYamlArrayError`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- 契约：`openspec/references/core-capabilities.md` 的 YAML 解析保护；本次保护 array 恢复结果。

### Dependency: `definitions.objectMeta`

- availability：existing
- source：`templates/api-resources/Definitions/_ObjectMeta.tpl`
- operation：consume
- 契约：模板契约注释；本次由 Route 模板以当前上下文委托渲染 metadata，保持不变。

### Dependency: `gateway-api.routing.tcpRouteSpec`

- availability：existing
- source：`templates/extensions/gateway-api/Routing/_TCPRouteSpec.tpl`
- operation：update
- input：调用上下文作为 `.`，Spec 字段与 metadata 字段同层扁平输入，Route `namespace` 用于父引用默认命名空间归一化。
- output：TCPRouteSpec 字段 YAML 片段；字段校验失败、数组越界或返回空内容时按模板前缀中断。
- ownership：Spec 模板负责字段读取、数组归一化/去空/去重/上限、字符串简写归一化调用与字段渲染；Definitions 负责引用字段校验与渲染。

### Dependency: `gateway-api.routing.tlsRouteSpec`

- availability：existing
- source：`templates/extensions/gateway-api/Routing/_TLSRouteSpec.tpl`
- operation：update
- input：调用上下文作为 `.`，Spec 字段与 metadata 字段同层扁平输入，Route `namespace` 用于父引用默认命名空间归一化。
- output：TLSRouteSpec 字段 YAML 片段；字段校验失败、数组越界或返回空内容时按模板前缀中断。
- ownership：Spec 模板负责字段读取、`hostnames` 与数组归一化/去空/去重/上限、字符串简写归一化调用与字段渲染；Definitions 负责引用字段校验与渲染。

### Dependency: `gateway-api.routing.udpRouteSpec`

- availability：existing
- source：`templates/extensions/gateway-api/Routing/_UDPRouteSpec.tpl`
- operation：update
- input：调用上下文作为 `.`，Spec 字段与 metadata 字段同层扁平输入，Route `namespace` 用于父引用默认命名空间归一化。
- output：UDPRouteSpec 字段 YAML 片段；字段校验失败、数组越界或返回空内容时按模板前缀中断。
- ownership：Spec 模板负责字段读取、数组归一化/去空/去重/上限、字符串简写归一化调用与字段渲染；Definitions 负责引用字段校验与渲染。

### Dependency: `gateway-api.definitions.parentReference`

- availability：existing
- source：`templates/extensions/gateway-api/Definitions/_ParentReference.tpl`
- operation：update
- input：ParentReference 字段对象 map（`group`、`kind`、`namespace`、`name`、`sectionName`、`port`），不包含 `ref` 包装或字符串简写。
- output：按 API 字段顺序渲染的 ParentReference YAML 字段片段；字段非法时以 `[gateway-api.definitions.parentReference]` 前缀中断。
- ownership：Definition 仅负责对象字段校验与渲染；字符串简写解析与对象归一化由 normalize 辅助模板及 Spec 父模板负责。

### Dependency: `gateway-api.definitions.parentReference.normalize`

- availability：unavailable
- source：无
- operation：add
- input：dict `{key, value}`，`key` 为字段路径，`value` 为已解码的 ParentReference 字符串简写。
- output：ParentReference 对象 map 的 YAML 文本；格式不合法时以 `[gateway-api.definitions.parentReference] <key>` 前缀中断。
- ownership：只做字符串简写匹配、捕获与对象 map 组装，不校验字段取值、不渲染字段。

### Dependency: `gateway-api.definitions.backendRef`

- availability：existing
- source：`templates/extensions/gateway-api/Definitions/_BackendRef.tpl`
- operation：update
- input：BackendRef 字段对象 map（`group`、`kind`、`name`、`namespace`、`port`、`weight`），不包含 `ref` 包装或字符串简写。
- output：按 API 字段顺序渲染的 BackendRef YAML 字段片段；字段非法时以 `[gateway-api.definitions.backendRef]` 前缀中断。
- ownership：Definition 仅负责对象字段校验与渲染；字符串简写解析与对象归一化由 normalize 辅助模板及 Spec 父模板负责。

### Dependency: `gateway-api.definitions.backendRef.normalize`

- availability：unavailable
- source：无
- operation：add
- input：dict `{key, value}`，`key` 为字段路径，`value` 为已解码的 BackendRef 字符串简写。
- output：BackendRef 对象 map 的 YAML 文本；格式不合法时以 `[gateway-api.definitions.backendRef] <key>` 前缀中断。
- ownership：只做字符串简写匹配、捕获与对象 map 组装，不校验字段取值、不渲染字段。

## 代码边界

### `templates/extensions/gateway-api/Definitions/_ParentReference.tpl`

- access：write
- operations：update `gateway-api.definitions.parentReference` 为对象 map 输入；add `gateway-api.definitions.parentReference.normalize`；update 契约注释与示例
- writable-scopes：`gateway-api.definitions.parentReference` 与 `gateway-api.definitions.parentReference.normalize` 的契约注释与 define 块

### `templates/extensions/gateway-api/Definitions/_BackendRef.tpl`

- access：write
- operations：update `gateway-api.definitions.backendRef` 为对象 map 输入；add `gateway-api.definitions.backendRef.normalize`；update 契约注释与示例
- writable-scopes：`gateway-api.definitions.backendRef` 与 `gateway-api.definitions.backendRef.normalize` 的契约注释与 define 块

### `templates/extensions/gateway-api/Routing/_TCPRoute.tpl`

- access：write
- operations：update `gateway-api.routing.tcpRoute` 的契约注释与示例为上下文扁平透传与 Spec 模板直读
- writable-scopes：`gateway-api.routing.tcpRoute` 的契约注释与 define 块

### `templates/extensions/gateway-api/Routing/_TLSRoute.tpl`

- access：write
- operations：update `gateway-api.routing.tlsRoute` 的契约注释与示例为上下文扁平透传与 Spec 模板直读
- writable-scopes：`gateway-api.routing.tlsRoute` 的契约注释与 define 块

### `templates/extensions/gateway-api/Routing/_UDPRoute.tpl`

- access：write
- operations：update `gateway-api.routing.udpRoute` 的契约注释与示例为上下文扁平透传与 Spec 模板直读
- writable-scopes：`gateway-api.routing.udpRoute` 的契约注释与 define 块

### `templates/extensions/gateway-api/Routing/_TCPRouteSpec.tpl`

- access：write
- operations：删除 `spec` 键提取并改为直读 `.`；实现 `parentRefs`、`rules`、`backendRefs` 的简写归一化调用、去空、去重与上限校验；失败字段路径去除 `spec.` 前缀；update 契约注释与示例
- writable-scopes：`gateway-api.routing.tcpRouteSpec` 的契约注释与 define 块

### `templates/extensions/gateway-api/Routing/_TLSRouteSpec.tpl`

- access：write
- operations：删除 `spec` 键提取并改为直读 `.`；实现 `parentRefs`、`hostnames`、`rules`、`backendRefs` 的简写归一化调用、去空、去重与上限校验；失败字段路径去除 `spec.` 前缀；update 契约注释与示例
- writable-scopes：`gateway-api.routing.tlsRouteSpec` 的契约注释与 define 块

### `templates/extensions/gateway-api/Routing/_UDPRouteSpec.tpl`

- access：write
- operations：删除 `spec` 键提取并改为直读 `.`；实现 `parentRefs`、`rules`、`backendRefs` 的简写归一化调用、去空、去重与上限校验；失败字段路径去除 `spec.` 前缀；update 契约注释与示例
- writable-scopes：`gateway-api.routing.udpRouteSpec` 的契约注释与 define 块

## 验证设计

- 最小有效场景：在最小 application Chart 中以真实模板渲染 TCPRoute、TLSRoute、UDPRoute 的合法扁平上下文（规则字符串简写与单元素数组、parentRefs 字符串/对象、TLS hostnames），核对 `apiVersion → kind → metadata → spec` 输出、字段顺序及 Spec 模板直读 `.`。
- 较完整有效场景：覆盖数组清洗与上限边界（`parentRefs` 32 项、`hostnames` 1024 项、`backendRefs` 16 项、`rules` 1 项）、重复项去重保留首次、`parentRefs` 默认值等价重复去重、空项丢弃、引用后缀形态与显式零权重。
- 关键失败场景：扁平上下文缺少必填 `rules`（含仅提供嵌套 `spec` 包装输入）、Definitions 直接接收字符串或 `ref` 包装、非法简写与缺少 kind、字段越界、`parentRefs` 同一父资源选择字段不一致、数组超限或清洗后为空、数组写法后端字符串元素。
- 真实依赖边界：验证加载 Chart 内真实 `base.*` 模板、真实 `definitions.objectMeta` 与本次更新的 gateway-api Definitions/Spec/Route 模板，不使用同名 fixture 替代。
