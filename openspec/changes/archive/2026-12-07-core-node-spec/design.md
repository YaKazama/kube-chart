# core.nodeSpec 节点规格渲染设计

## 技术目标

- capability：`core.nodeSpec`
- artifact-type：Helm 命名模板（library Chart）
- target：`templates/api-resources/Core/_NodeSpec.tpl` 中的 `core.nodeSpec`

## 设计决策

### Decision: 字段顺序与可选性

- requirements：`NodeSpec 字段顺序与可选性`
- choice：按 `podCIDR`、`podCIDRs`、`providerID`、`taints`、`unschedulable` 顺序逐字段完成「取值 → 归一化 → 渲染」闭环；每个字段用 `base.get` 取值，均不传 `required`。
- rationale：字段顺序取自 v1.36.0 NodeSpec 参考；可选字段使用 `base.get` 默认 `required=false`，由核心能力契约规定。

### Decision: 字段白名单

- requirements：`不支持的字段`
- choice：模板只对五个字段取值，不读取 `configSource`、`externalID` 及其他键，也不为其增加拒绝分支。
- rationale：未读取的键不会进入输出；规格要求忽略而非失败，无需额外过滤。

### Decision: 字符串字段渲染

- requirements：`字符串字段`
- choice：`podCIDR`、`providerID` 的 `base.get` 结果交 `base.string.normalize` 解码并 `trim`，非空时用 `base.field` 的 `quote` 渲染。
- rationale：与 `core.podSpec` 既有字符串字段模式一致；`base.string.normalize` 对非 string 标量中断，空与 null 返回空字符串。

### Decision: podCIDRs 元素校验与去空

- requirements：`podCIDRs 字符串数组`
- choice：`base.get` 后 `fromYamlArray`，用 `base.isFromYamlArrayError` 排除解析错误；逐元素 `kindIs "string"` 门禁；以 `base.env` 的 `SPLIT.COMMA` 作为显式拆分正则传入 `base.slice.cleanup`，由该能力完成拆分、trim、去空与去重；结果经 `fromYamlArray` 恢复后超过 2 个条目中断，非空时用 `base.field` 的 `base.slice` 输出。
- rationale：复用 `base.slice.cleanup` 的集合清洗能力替代自实现 `mustWithout`；显式传入 `SPLIT.COMMA` 避免默认 `SPLIT.ALL` 拆碎 CIDR；NodeSpec 规定 `podCIDRs` 最多 2 个条目。

### Decision: taints 委托、去空与去重

- requirements：`taints 委托、去空与去重`
- choice：`base.get` → `fromYamlArray` → 逐项 `kindIs "map"` 门禁 → `include "definitions.taint"` → `fromYaml` 并用 `base.isFromYamlError` 排除错误 → 丢弃空结果 → `mustUniq` → `base.field` 的 `base.slice` 输出。
- rationale：与 `core.podSpec` 的 `tolerations`、`topologySpreadConstraints` 处理一致；去重复用 `mustUniq` 的完整结构相等语义并保留首个，不自定义比较键。

### Decision: unschedulable 布尔

- requirements：`unschedulable 布尔`
- choice：`base.get` 结果 `trim` 后交 `base.scalar.bool`；结果非空时用 `base.field` 的 `base.bool` 输出，显式 `false` 同样输出。
- rationale：`base.scalar.bool` 只接受 bool 或 `true`/`false` 字面量；显式 `false` 是有效配置，不能用真值判断吞掉。

### Decision: 空输出

- requirements：`NodeSpec 字段顺序与可选性`
- choice：所有字段不生效时输出空内容，不 `fail`。
- rationale：既有 `core.node` 已对 `core.nodeSpec` 的空输出中断，子模板不重复最终空值门禁。

## 依赖契约

### Dependency: `base.get`

- availability：`existing`
- source：`templates/base/_get.tpl`
- operation：`consume`
- input：`list <上下文> <点分路径>`；本模板省略选项 dict。
- output：可 `fromYaml` 解析的 YAML 字符串；路径缺失返回空输出。
- ownership：`base.get` 负责数据源优先级、同级别名与跨来源合并；本模板负责字段类型判断和生效条件。

### Dependency: `base.string.normalize`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`base.get` 的原始 YAML 标量文本。
- output：解码后的 string；空输入返回空字符串；非 string 标量中断。
- ownership：`base.string.normalize` 只做标量解码与类型门禁；`trim` 与非空判断由本模板完成。

### Dependency: `base.scalar.bool`

- availability：`existing`
- source：`templates/base/_scalar.tpl`
- operation：`consume`
- input：raw string，或 `list [raw, insensitive]`；本模板传 raw string，使用默认大小写敏感。
- output：`true`/`false` 文本或空字符串；无法归一化的输入中断。
- ownership：`base.scalar.bool` 负责 YAML 标量解码与布尔归一化；字段生效判断由本模板完成。

### Dependency: `base.field`

- availability：`existing`
- source：`templates/base/_field.tpl`
- operation：`consume`
- input：`list <key> <value> <渲染模板>`；渲染参数分别为 `quote`、`base.slice`、`base.bool`。
- output：渲染结果非空时输出 YAML 键值对，否则输出空内容；非法渲染模板或类型不匹配中断。
- ownership：`base.field` 只负责单个键值对渲染；取值、判空和生效条件由本模板完成。

### Dependency: `base.bool`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：bool 或 `true`/`false` 字符串；由 `base.field` 以渲染模板名调用。
- output：布尔文本；其他输入中断。
- ownership：`base.bool` 只执行最终布尔类型门禁与渲染。

### Dependency: `base.slice`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：slice；由 `base.field` 以渲染模板名调用。
- output：YAML 数组文本，空 slice 渲染为 `[]`；非 slice 中断。
- ownership：`base.slice` 只执行集合序列化与类型门禁；空集合省略由本模板在调用前判断。

### Dependency: `base.slice.cleanup`

- availability：`existing`
- source：`templates/base/_collection.tpl`
- operation：`consume`
- input：`list <数据> <拆分正则>`；本模板传原始 array 与 `SPLIT.COMMA`，其余参数使用默认值。
- output：YAML 列表文本；按拆分正则拆分字符串、trim 条目、递归展开嵌套 slice、去重并剔除空字符串。
- ownership：`base.slice.cleanup` 负责集合清洗、去重与去空；元素类型门禁由本模板在调用前完成。

### Dependency: `base.env`

- availability：`existing`
- source：`templates/base/_env.tpl`
- operation：`consume`
- input：空字符串。
- output：可 `fromYaml` 解析的常量 Map。
- ownership：只提供 `SPLIT.COMMA` 等共享常量，不定义字段行为。

### Dependency: `base.isFromYamlError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`fromYaml` 返回值。
- output：`true`/`false` 布尔字符串。
- ownership：只识别解析错误形态，不解析错误内容。

### Dependency: `base.isFromYamlArrayError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`fromYamlArray` 返回值。
- output：`true`/`false` 布尔字符串。
- ownership：只识别解析错误形态，不解析错误内容。

### Dependency: `definitions.taint`

- availability：`unavailable`
- source：无
- operation：`consume`
- input：单条 Taint map，作为 `include` 上下文。
- output：Taint 字段片段或空内容；非法 YAML 由本模板中断。
- ownership：`definitions.taint` 拥有 Taint 字段渲染与字段级判空；本模板只负责逐项调用、空结果丢弃、去重与数组输出。本 change 不创建该模板。

## 代码边界

### `templates/api-resources/Core/_NodeSpec.tpl`

- access：`write`
- operations：新增 `core.nodeSpec` 的 `define`、整体契约注释和五个字段处理块。
- writable-scopes：新文件全部内容。

### `templates/api-resources/Core/_Node.tpl`

- access：`read`
- operations：确认 `include "core.nodeSpec" . | fromYaml`、`base.isFromYamlError` 与空输出中断的既有调用契约。

## 验证设计

- 真实依赖：`base.*` 均存在于 `templates/base/`；`definitions.taint` 为 unavailable，验证 Chart 需注入最小 `definitions.taint` fixture，仅证明 `core.nodeSpec` 自身的调用、去空与去重行为。
- 最小有效：仅 `podCIDR`，以及所有字段缺失两个场景。
- 较完整有效：五个字段同时提供，`podCIDRs` 含空元素、重复项与逗号分隔值，`taints` 含重复项与空渲染项，`unschedulable: false`。
- 关键失败：`taints` 非数组、taint 项非对象、`podCIDR` 非 string、`podCIDRs` 非数组、元素非 string、去重后超过 2 个条目、`unschedulable` 非法布尔、`definitions.taint` 返回非法 YAML。
- 实际执行：在 `/tmp/sd-kube-chart/` 新建最小 application Chart，用 `helm template` 运行上述场景。
