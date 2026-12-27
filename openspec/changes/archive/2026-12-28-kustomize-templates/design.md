# Kustomize 模板与完整示例设计

## 技术目标

- capability：`kustomize.kustomization`
- artifact-type：`Helm 命名模板`
- target：`templates/extensions/kustomize/_Kustomization.tpl`

## 设计决策

### Decision: 固定资源身份与输出顺序

- requirements：`固定资源身份与字段顺序`
- choice：顶层 `define` 先设置 `_rkind`、`_kind` 为 `Kustomization` 并移除 `_pkind`，固定输出 `apiVersion` 与 `kind`，再按 `api/types/kustomization.go` 声明顺序逐字段取值、委托与渲染。
- rationale：与现有资源模板一致，输出稳定且便于 diff。

### Decision: 顶层模板与 Definitions 分层

- requirements：`元数据与映射字段`、`标签字段`、`补丁字段`、`镜像字段`、`替换字段`、`副本字段`、`变量字段`、`排序选项字段`、`生成器字段`、`Helm 字段`、`构建元数据字段`
- choice：顶层只负责顶层字段取值、列表解析与错误包装；`metadata`、`stringMap` 等可复用结构及嵌套结构委托 `kustomize.definitions.*`，文件统一放 `Definitions/`。
- rationale：遵循扩展项目命名规则与共享结构归属，避免重复解析逻辑。

### Decision: openapi 二选一

- requirements：`元数据与映射字段`
- choice：`openapi` 委托 `kustomize.definitions.openAPI`；空对象省略，非空对象仅允许 `path` 或 `version` 之一非空，同时设置或均未提供非空值（含仅未知键）时 `fail`，不校验 `version` 是否为内置版本。
- rationale：用户已确认限定二选一，版本合法性属 kustomize 运行期。

### Decision: 字符串解码与引号

- requirements：`元数据与映射字段`、`镜像字段`、`替换字段`、`Helm 字段`
- choice：可选字符串经 `base.string.normalize` 解码并 trim 后空串省略；`images[].name`、`newName`、`newTag`、`digest`、`tagSuffix`、`version`、`kubeVersion`、`nameTemplate`、`sourceValue`、`delimiter`、`encoding` 使用 `quote` 输出。
- rationale：防止数字/布尔样式或含 YAML 特殊字符的值类型漂移。

### Decision: 枚举归一化

- requirements：`排序选项字段`、`生成器字段`、`Helm 字段`、`构建元数据字段`
- choice：`behavior`、`valuesMerge`、`sortOptions.order`、`buildMetadata[]` 经 `base.string.enum` 大小写不敏感归一化为官方拼写，再由 `base.field` 允许值列表做大小写敏感终检。
- rationale：统一枚举规则，非法值立即中断并给出合法集合。

### Decision: 布尔与整数

- requirements：`通用类型、枚举与失败边界`、`副本字段`、`替换字段`
- choice：boolean 经 `base.scalar.bool` 归一化后按非空输出；`replica.count` 经 `base.scalar.int` 后以 `< 0` 失败；`fieldOptions.index` 经 `base.signedInt` 转 `int` 后用 `base.int` 输出。
- rationale：复用既有标量归一化；`base.int` 字符串分支不接受负号，需先转 int。

### Decision: 互斥与必填失败

- requirements：`补丁字段`、`替换字段`、`变量字段`、`通用类型、枚举与失败边界`
- choice：互斥、必填与必填对象为空对象的校验在 Definitions 层 `fail`，消息为 `[kustomize.definitions.<能力>] <字段>: <原因>`；顶层列表解析与列表元素为空对象失败使用 `[kustomize.kustomization] <字段>: <原因>`。
- rationale：符合失败消息统一格式，调用方可按前缀定位。

### Decision: vars fieldPath 兼容别名

- requirements：`变量字段`
- choice：`fieldref` 读取 `fieldPath` 优先，为空时回退 `fieldpath`；两者均非空且值不同则 `fail`；输出键统一为 `fieldPath`。
- rationale：用户确认兼容参考页拼写，同时保持规范输出。

### Decision: 内容不解释

- requirements：`字符串列表字段`、`补丁字段`、`生成器字段`、`Helm 字段`
- choice：路径、patch 文本、KV 条目、OpenAPI schema 与 Helm values 一律按不透明字符串或任意值映射投影，不读取文件、不解析内联 KRM、不校验运行期语义。
- rationale：模板只做 values 投影，运行期语义由 kustomize 与 Helm 负责。

### Decision: 空值与集合省略

- requirements：`字符串列表字段`、`通用类型、枚举与失败边界`
- choice：可选空串、仅空白、空 map 与空 slice 一律省略；非空集合交给 `base.map`/`base.slice` 输出，不对空集合调用渲染。
- rationale：遵循可选集合统一省略与字段生效判断规则。

### Decision: 示例与文档同步

- requirements：`工程规则：用户文档规则`
- choice：新增单文件 `examples/kustomize/Kustomization.yaml`（结构参考与可复制示例），并在 `examples/README.md`、`templates/extensions/README.md` 各新增对应章节。
- rationale：用户已确认交付形态与 README 同步范围。

## 依赖契约

### Dependency: `base.get`

- availability：`existing`
- source：`templates/base/_get.tpl`
- operation：`consume`
- input：`list [上下文, 点分路径, 可选选项 dict]`，选项键限定 `type`、`allowEmpty`、`required`、`alias`、`mergeMode`、`debug`
- output：YAML 字符串；未命中或非必填缺失返回空输出；必填缺失以 `[base.get]` 中断
- ownership：契约见 [`core-capabilities.md`](../references/core-capabilities.md#baseget)；本层只提供路径与选项并恢复 YAML，不改数据源优先级与别名语义

### Dependency: `base.field`

- availability：`existing`
- source：`templates/base/_field.tpl`
- operation：`consume`
- input：`list [key, value, 可选渲染模板, 可选允许值列表]`
- output：单个 `key: value` YAML 字段；空渲染结果不输出；失败前缀 `[base.field]`
- ownership：契约见 [`core-capabilities.md`](../references/core-capabilities.md#basefield)；本层只选择渲染模板与允许值列表

### Dependency: `base.map`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：map；空 map 渲染 `{}`
- output：YAML 字符串；非 map 以 `[base.map]` 中断
- ownership：契约见 [`core-capabilities.md`](../references/core-capabilities.md#basefield)；本层只在非空集合时委托

### Dependency: `base.slice`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：slice；空 slice 渲染 `[]`
- output：YAML 字符串；非 slice 以 `[base.slice]` 中断
- ownership：契约见 [`core-capabilities.md`](../references/core-capabilities.md#basefield)；本层只在非空集合时委托

### Dependency: `base.string`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：非空 string；首尾空白 trim 后为空或非字符串中断
- output：字符串文本；失败前缀 `[base.string]`
- ownership：由 `base.field` 默认渲染与 `quote` 路由调用，本层不直接 include

### Dependency: `base.bool`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：bool 或任意大小写 `true`/`false` 字符串
- output：小写 `true`/`false` 文本；非法以 `[base.bool]` 中断
- ownership：由 `base.field` 渲染归一化后的 boolean

### Dependency: `base.int`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：int、int64、整数值 float64 或无符号十进制整数字符串
- output：十进制整数文本；字符串分支不接受负号
- ownership：本层先把有符号结果转为 int 再交给 `base.field`，避免负数字符串被拒绝

### Dependency: `base.signedInt`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：int、int64、整数值 float64 或带符号十进制整数字符串；空串会中断
- output：带符号十进制整数文本；非法以 `[base.signedInt]` 中断
- ownership：本层先判空再调用，仅用于 `fieldOptions.index`

### Dependency: `base.scalar.bool`

- availability：`existing`
- source：`templates/base/_scalar.tpl`
- operation：`consume`
- input：raw string（`base.get` 输出文本）
- output：未设置返回空字符串；有效值返回大写无关的归一化 `true`/`false`
- ownership：契约见 [`core-capabilities.md`](../references/core-capabilities.md#yaml-标量归一化)；本层负责 `trim` 与空值省略

### Dependency: `base.scalar.int`

- availability：`existing`
- source：`templates/base/_scalar.tpl`
- operation：`consume`
- input：raw string 或 `list [raw, allowQuoted]`
- output：未设置返回空字符串；整数值返回整数文本；非法由 `[base.scalar.int]`/`[base.int]` 中断
- ownership：本层对必填空串给出必填失败，仅用于 `replica.count`

### Dependency: `base.string.normalize`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：raw string（YAML 标量文本）
- output：string；空或 `null` 返回空字符串；非字符串标量或非法 YAML 以 `[base.string.normalize]` 中断
- ownership：契约见 [`core-capabilities.md`](../references/core-capabilities.md#yaml-标量归一化)；本层负责 trim、空省与后续类型分支

### Dependency: `base.string.enum`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`list [字符串, 非空允许值列表]`
- output：允许值列表中的官方拼写；未命中以 `[base.string.enum]` 中断并给出列表
- ownership：契约见 [`core-capabilities.md`](../references/core-capabilities.md#yaml-标量归一化)；本层先 normalize 再调用，不重复大小写匹配

### Dependency: `base.isFromYamlError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：任意值（`fromYaml` 返回值）
- output：字符串 `"true"` 或 `"false"`
- ownership：本层用于所有 `fromYaml` 结果错误保护

### Dependency: `base.isFromYamlArrayError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：任意值（`fromYamlArray` 返回值）
- output：字符串 `"true"` 或 `"false"`
- ownership：本层用于所有 `fromYamlArray` 结果错误保护

## 代码边界

### `templates/extensions/kustomize/_Kustomization.tpl`

- access：`write`
- operations：新增 `define kustomize.kustomization`
- writable-scopes：`整文件（新建）`

### `templates/extensions/kustomize/Definitions/_Metadata.tpl`

- access：`write`
- operations：新增 `define kustomize.definitions.metadata`
- writable-scopes：`整文件（新建）`

### `templates/extensions/kustomize/Definitions/_OpenAPI.tpl`

- access：`write`
- operations：新增 `define kustomize.definitions.openAPI`
- writable-scopes：`整文件（新建）`

### `templates/extensions/kustomize/Definitions/_StringMap.tpl`

- access：`write`
- operations：新增 `define kustomize.definitions.stringMap`
- writable-scopes：`整文件（新建）`

### `templates/extensions/kustomize/Definitions/_FieldSpec.tpl`

- access：`write`
- operations：新增 `define kustomize.definitions.fieldSpec`
- writable-scopes：`整文件（新建）`

### `templates/extensions/kustomize/Definitions/_Label.tpl`

- access：`write`
- operations：新增 `define kustomize.definitions.label`
- writable-scopes：`整文件（新建）`

### `templates/extensions/kustomize/Definitions/_Selector.tpl`

- access：`write`
- operations：新增 `define kustomize.definitions.selector`
- writable-scopes：`整文件（新建）`

### `templates/extensions/kustomize/Definitions/_PatchOptions.tpl`

- access：`write`
- operations：新增 `define kustomize.definitions.patchOptions`
- writable-scopes：`整文件（新建）`

### `templates/extensions/kustomize/Definitions/_Patch.tpl`

- access：`write`
- operations：新增 `define kustomize.definitions.patch`
- writable-scopes：`整文件（新建）`

### `templates/extensions/kustomize/Definitions/_Image.tpl`

- access：`write`
- operations：新增 `define kustomize.definitions.image`
- writable-scopes：`整文件（新建）`

### `templates/extensions/kustomize/Definitions/_VarTarget.tpl`

- access：`write`
- operations：新增 `define kustomize.definitions.varTarget`
- writable-scopes：`整文件（新建）`

### `templates/extensions/kustomize/Definitions/_FieldSelector.tpl`

- access：`write`
- operations：新增 `define kustomize.definitions.fieldSelector`
- writable-scopes：`整文件（新建）`

### `templates/extensions/kustomize/Definitions/_Var.tpl`

- access：`write`
- operations：新增 `define kustomize.definitions.var`
- writable-scopes：`整文件（新建）`

### `templates/extensions/kustomize/Definitions/_KvPairSources.tpl`

- access：`write`
- operations：新增 `define kustomize.definitions.kvPairSources`
- writable-scopes：`整文件（新建）`

### `templates/extensions/kustomize/Definitions/_GeneratorOptions.tpl`

- access：`write`
- operations：新增 `define kustomize.definitions.generatorOptions`
- writable-scopes：`整文件（新建）`

### `templates/extensions/kustomize/Definitions/_ConfigMapGenerator.tpl`

- access：`write`
- operations：新增 `define kustomize.definitions.configMapGenerator`
- writable-scopes：`整文件（新建）`

### `templates/extensions/kustomize/Definitions/_SecretGenerator.tpl`

- access：`write`
- operations：新增 `define kustomize.definitions.secretGenerator`
- writable-scopes：`整文件（新建）`

### `templates/extensions/kustomize/Definitions/_HelmGlobals.tpl`

- access：`write`
- operations：新增 `define kustomize.definitions.helmGlobals`
- writable-scopes：`整文件（新建）`

### `templates/extensions/kustomize/Definitions/_HelmChart.tpl`

- access：`write`
- operations：新增 `define kustomize.definitions.helmChart`
- writable-scopes：`整文件（新建）`

### `templates/extensions/kustomize/Definitions/_FieldOptions.tpl`

- access：`write`
- operations：新增 `define kustomize.definitions.fieldOptions`
- writable-scopes：`整文件（新建）`

### `templates/extensions/kustomize/Definitions/_ReplacementSource.tpl`

- access：`write`
- operations：新增 `define kustomize.definitions.replacementSource`
- writable-scopes：`整文件（新建）`

### `templates/extensions/kustomize/Definitions/_ReplacementTarget.tpl`

- access：`write`
- operations：新增 `define kustomize.definitions.replacementTarget`
- writable-scopes：`整文件（新建）`

### `templates/extensions/kustomize/Definitions/_Replacement.tpl`

- access：`write`
- operations：新增 `define kustomize.definitions.replacement`
- writable-scopes：`整文件（新建）`

### `templates/extensions/kustomize/Definitions/_LegacySortOptions.tpl`

- access：`write`
- operations：新增 `define kustomize.definitions.legacySortOptions`
- writable-scopes：`整文件（新建）`

### `templates/extensions/kustomize/Definitions/_SortOptions.tpl`

- access：`write`
- operations：新增 `define kustomize.definitions.sortOptions`
- writable-scopes：`整文件（新建）`

### `templates/extensions/kustomize/Definitions/_Replica.tpl`

- access：`write`
- operations：新增 `define kustomize.definitions.replica`
- writable-scopes：`整文件（新建）`

### `examples/kustomize/Kustomization.yaml`

- access：`write`
- operations：新增 `kustomize.kustomization` values 结构参考与最小、完整可复制示例
- writable-scopes：`整文件（新建）`

### `examples/README.md`

- access：`write`
- operations：新增 `kustomize.kustomization` 章节
- writable-scopes：`末尾新增 kustomize.kustomization 章节`

### `templates/extensions/README.md`

- access：`write`
- operations：新增 Kustomize 文档参考章节
- writable-scopes：`新增 Kustomize 文档参考章节`

## 验证设计

- 最小有效：仅提供 `namePrefix`、`namespace`、`resources` 的 values 调用 `kustomize.kustomization`，输出仅包含固定 `apiVersion`/`kind` 与按固定顺序的三个字段。
- 较完整有效：使用 `tmp-draft.md` 第 7.2 节完整 values 渲染，字段顺序与第 7.3 节一致（按本设计的引号规则输出相等语义）；把渲染结果放入 `/tmp` 临时支撑文件树（含 resources、patches、replacements、chart 等临时 fixture 文件，不提交仓库），执行 `kubectl kustomize --enable-helm` 期望 exit 0，产出 6 个 ConfigMap、1 个 Deployment、1 个 Secret、1 个 Service。
- 镜像字符串语义：`images[].name`、`newName`、`newTag`、`digest`、`tagSuffix` 提供数字或布尔样式字符串时输出保留引号，YAML 解析后仍为 string。
- 关键失败：分别构造 `patches` 同时设置 `path`/`patch`、`patchesJson6902` 缺 `target.name`、`openapi` 同时设置 `path`/`version`、`replacements` 同时设置 `source`/`sourceValue`、`vars[].fieldref` 的 `fieldPath` 与 `fieldpath` 值冲突、非法枚举、非法 boolean、空列表元素、负 `count`、非字符串映射值输入，均中断且消息带 `[kustomize.kustomization]` 或 `[kustomize.definitions.<能力>]` 前缀。
- 证据边界：真实依赖为 `templates/base/` 既有模板，可核对摘要；完整示例的支撑文件树是临时 fixture，只证明示例可被构建，不进入仓库；`examples/kustomize/Kustomization.yaml` 与 README 不参与渲染断言。
