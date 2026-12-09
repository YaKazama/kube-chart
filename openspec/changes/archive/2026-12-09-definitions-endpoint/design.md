# definitions.endpoint 设计

## 技术目标

- capability：`definitions.endpoint`
- artifact-type：Helm 命名模板
- target：`templates/api-resources/Definitions/_Endpoint.tpl`

## 设计决策

### Decision: 模板拆分与调用编排

- requirements：`Endpoint 字段片段渲染`、`EndpointConditions 字段片段渲染`、`EndpointHints 归一化与委托`、`ForNode 与 ForZone 字段片段渲染`、`targetRef 归一化与委托`
- choice：新增五个模板文件，全部入口要求原生 map；`definitions.endpoint` 按官方文档顺序编排字段；`conditions` 委托 `definitions.endpointConditions`，`hints` 委托 `definitions.endpointHints`；`definitions.endpointHints` 逐元素委托 `definitions.forNode` 与 `definitions.forZone`。
- rationale：每个 Kubernetes 类型对应同名的独立模板，`ForZone` 不复用 `ForNode` 的公开入口；调用层级与 [`_EndpointSubset.tpl`](../../../templates/api-resources/Definitions/_EndpointSubset.tpl) 的组合结构一致。

### Decision: addresses 归一化与校验

- requirements：`Endpoint 字段片段渲染`
- choice：使用 `base.get` 以必填模式读取 `addresses`；直接 `fromYamlArray` 恢复 string array；交给 `base.slice.cleanup`，分隔符使用 `$const.SPLIT.SPACE_COMMA`；清洗结果按 1–100 计数，并逐项用 `$const.NET.IPV4` 或 `$const.NET.IPV6` 校验后通过 `base.field` 与 `base.slice` 渲染。
- rationale：`base.slice.cleanup` 已提供 trim、去重、去空能力；数量与 IP 规则来自 Draft 已确认的官方文档约束。

### Decision: 可选标量与 map 字段渲染

- requirements：`Endpoint 字段片段渲染`
- choice：`hostname` 经 `base.string.normalize` 与 trim 后交 `base.rfc` 的 `1123` 模式；`nodeName`、`zone` 只做 `base.string.normalize` 与 trim；`deprecatedTopology` 用 `fromYaml` 恢复为 map 后交 `base.field` 与 `base.map`；空值统一跳过。
- rationale：只对 Draft 明确要求校验的 `hostname` 使用 RFC 校验；`deprecatedTopology` 不做键值语义校验。

### Decision: conditions 布尔处理

- requirements：`EndpointConditions 字段片段渲染`
- choice：入参契约为原生 map；按 `ready`、`serving`、`terminating` 顺序逐项读取 raw，交 `base.scalar.bool` 归一化；结果非空时通过 `base.field` 与 `base.bool` 渲染。
- rationale：保持显式 `false` 与缺失/`null` 的可区分语义；布尔合法值判定委托既有 `base.bool`。

### Decision: hints 清洗与委托

- requirements：`EndpointHints 归一化与委托`
- choice：`definitions.endpointHints` 遍历 `forNodes`、`forZones`；用 `fromYamlArray` 恢复数组；string 元素归一化为 `dict "name" (trim <值>)`，map 元素直接使用，其他元素类型中断；逐元素调用 `definitions.forNode`/`definitions.forZone`，解析非空 map 输出并回收；回收结果用 `mustUniq` 去重并保留首次顺序；超过 8 项时中断；通过 `base.field` 与 `base.slice` 渲染。
- rationale：元素类型判断紧邻委托执行，子模板保持单对象 map 契约；空 `name` 由子模板的 `if $name` 省略，去重由 `mustUniq` 承担。

### Decision: ForNode 与 ForZone 名称校验

- requirements：`ForNode 与 ForZone 字段片段渲染`
- choice：两个模板都接受原生 map；`base.get` 取 `name`，`base.string.normalize` 与 trim 后由 `if $name` 控制输出；非空时交 `base.rfc` 的 `1123sub` 模式，并用 `base.field` 渲染 `name`。
- rationale：Node 名称规则为 RFC 1123 子域名；空 `name` 不输出；子模板不承担去重与最多 8 项校验。

### Decision: targetRef 解析与委托

- requirements：`targetRef 归一化与委托`
- choice：先按 map 分支使用 `fromYaml`；失败时用 `fromYamlArray` 排除 slice 并中断；再用 `base.scalar` 取 string；string 包装为 `x target(<value>)` 后使用 `$const.K8S.ENDPOINT_ADDRESS` 全量匹配，按 `name`、`namespace`、`kind`、`apiVersion`、`uid`、`resourceVersion`、`fieldPath` 顺序提取非空字段；结果交 `definitions.objectReference`，解析输出后通过 `base.field` 与 `base.map` 渲染。
- rationale：与 [`_PersistentVolumeSpec.tpl`](../../../templates/api-resources/Core/_PersistentVolumeSpec.tpl) 中 `claimRef` 的字符串解析语义一致。

## 依赖契约

### Dependency: `base.get`

- availability：existing
- source：`templates/base/_get.tpl`
- operation：consume
- input：`list <上下文> <点分路径> [选项]`
- output：可 `fromYaml` 解析的 YAML 字符串；缺失时为空
- ownership：取值、合并与序列化；字段语义由本 change 承担

### Dependency: `base.field`

- availability：existing
- source：`templates/base/_field.tpl`
- operation：consume
- input：`list <key> <value> [渲染模板]`
- output：YAML 键值片段；值为空时不输出
- ownership：最终字段输出；字段生效判断由本 change 承担

### Dependency: `base.string.normalize`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- input：单行 YAML 标量文本
- output：string 或空字符串；非法类型中断
- ownership：标量解码；字段 trim 与格式校验由本 change 承担

### Dependency: `base.rfc`

- availability：existing
- source：`templates/base/_k8s.tpl`
- operation：consume
- input：string 或 `list [值, 模式]`，模式为 `1123` 或 `1123sub`
- output：校验通过的字符串；非法时中断
- ownership：RFC 命名校验

### Dependency: `base.scalar.bool`

- availability：existing
- source：`templates/base/_scalar.tpl`
- operation：consume
- input：raw 字符串
- output：`true`、`false` 或空字符串；非法时中断
- ownership：布尔标量解码

### Dependency: `base.scalar`

- availability：existing
- source：`templates/base/_scalar.tpl`
- operation：consume
- input：raw 标量文本
- output：含 `kind` 与 `value` 的 YAML map；非法标量中断
- ownership：标量解码与类型识别

### Dependency: `base.bool`

- availability：existing
- source：`templates/base/_types.tpl`
- operation：consume
- input：布尔值或字面量字符串 `true`/`false`
- output：布尔文本；非法时中断
- ownership：布尔渲染校验

### Dependency: `base.map`

- availability：existing
- source：`templates/base/_types.tpl`
- operation：consume
- input：map
- output：YAML map 文本；非 map 中断
- ownership：map 渲染与数字归一化

### Dependency: `base.slice`

- availability：existing
- source：`templates/base/_types.tpl`
- operation：consume
- input：slice
- output：YAML 数组文本；非 slice 中断
- ownership：数组渲染与数字归一化

### Dependency: `base.slice.cleanup`

- availability：existing
- source：`templates/base/_collection.tpl`
- operation：consume
- input：`list [string 或 slice, 分隔正则]`
- output：YAML 数组文本；已拆分、trim、去重、去空
- ownership：字符串数组清洗

### Dependency: `base.isFromYamlError`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- input：`fromYaml` 返回值
- output：`true` 或 `false`
- ownership：YAML map 解析错误识别

### Dependency: `base.isFromYamlArrayError`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- input：`fromYamlArray` 返回值
- output：`true` 或 `false`
- ownership：YAML array 解析错误识别

### Dependency: `base.env`

- availability：existing
- source：`templates/base/_env.tpl`
- operation：consume
- input：空字符串
- output：含 `SPLIT.SPACE_COMMA`、`K8S.ENDPOINT_ADDRESS`、`NET.IPV4`、`NET.IPV6` 的 YAML map
- ownership：常量来源

### Dependency: `definitions.objectReference`

- availability：existing
- source：`templates/api-resources/Definitions/_ObjectReference.tpl`
- operation：consume
- input：原生 map
- output：ObjectReference YAML map 片段；全部字段为空时为空字符串
- ownership：ObjectReference 字段渲染；targetRef 的 string 解析与空值判断由本 change 承担

## 代码边界

### `templates/api-resources/Definitions/_Endpoint.tpl`

- access：write
- operations：add `definitions.endpoint`
- writable-scopes：新文件全部内容

### `templates/api-resources/Definitions/_EndpointConditions.tpl`

- access：write
- operations：add `definitions.endpointConditions`
- writable-scopes：新文件全部内容

### `templates/api-resources/Definitions/_EndpointHints.tpl`

- access：write
- operations：add `definitions.endpointHints`
- writable-scopes：新文件全部内容

### `templates/api-resources/Definitions/_ForNode.tpl`

- access：write
- operations：add `definitions.forNode`
- writable-scopes：新文件全部内容

### `templates/api-resources/Definitions/_ForZone.tpl`

- access：write
- operations：add `definitions.forZone`
- writable-scopes：新文件全部内容

### `templates/api-resources/Definitions/_ObjectReference.tpl`

- access：read
- operations：consume `definitions.objectReference`
- writable-scopes：无

### `templates/api-resources/Core/_PersistentVolumeSpec.tpl`

- access：read
- operations：参考 `claimRef` 的 string 解析顺序
- writable-scopes：无

### `templates/api-resources/Definitions/_EndpointSubset.tpl`

- access：read
- operations：参考 array 清洗与子模板委托结构
- writable-scopes：无

### `templates/base/_get.tpl`

- access：read
- operations：consume `base.get`
- writable-scopes：无

### `templates/base/_field.tpl`

- access：read
- operations：consume `base.field`
- writable-scopes：无

### `templates/base/_convert.tpl`

- access：read
- operations：consume `base.string.normalize`、`base.isFromYamlError`、`base.isFromYamlArrayError`
- writable-scopes：无

### `templates/base/_k8s.tpl`

- access：read
- operations：consume `base.rfc`
- writable-scopes：无

### `templates/base/_scalar.tpl`

- access：read
- operations：consume `base.scalar.bool`、`base.scalar`
- writable-scopes：无

### `templates/base/_types.tpl`

- access：read
- operations：consume `base.bool`、`base.map`、`base.slice`
- writable-scopes：无

### `templates/base/_collection.tpl`

- access：read
- operations：consume `base.slice.cleanup`
- writable-scopes：无

### `templates/base/_env.tpl`

- access：read
- operations：consume `base.env`
- writable-scopes：无

## 验证设计

- 最小有效：仅提供 `addresses`，在 `/tmp/sd-kube-chart/` 最小 application Chart 中执行 `helm template`，断言只输出 `addresses` 且值为合法 IP 数组。
- 完整有效：提供全部字段、conditions 显式 `false`、hints 含 string array 与 map array、重复/空 name、targetRef string、string array addresses，断言字段顺序、去重去空、最多 8 项与委托结果符合规格。
- 关键失败：分别构造缺失/非数组/非法 addresses、非法 hostname、超过 8 项 hints、非法 name、非法 targetRef string、非 map conditions/hints、非 string/非 map 的 hints 元素，断言 `helm template` 中断并命中对应模板前缀。
