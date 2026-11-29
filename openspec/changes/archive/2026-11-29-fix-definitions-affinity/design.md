# definitions.affinity 原生输入兼容设计

## 技术目标

- capability：`definitions.affinity`
- artifact-type：Helm library Chart 命名模板
- target：`definitions.affinity`

## 设计决策

### Decision: 父层纯委托

- requirements：`逐级职责与失败归属`、`类型与空值边界`
- choice：`definitions.affinity` 对三个子结构只执行 `base.get`、`fromYaml`、YAML 错误保护、`base.field` 输出和子模板委托；删除 `definitions.affinity.schedulingTerm`，不读取 `preferred`、`required` 或任何术语字段。
- rationale：draft 约束要求逐级处理；父层继续归一化会造成双层处理和错误归属错位。

### Decision: 子结构自管调度键

- requirements：`抽象兼容输入`、`冲突输入中断`
- choice：`definitions.nodeAffinity`、`definitions.podAffinity`、`definitions.podAntiAffinity` 各自新增同文件私有 `*.schedulingValue` 辅助模板；辅助模板用 `base.get` 分别读取短键与长键并保留同级 `*Alias`，两者均存在非空取值时中断，否则返回唯一非空取值的原始 YAML 字符串。
- rationale：`preferred`、`required` 属于子结构自身键，由子结构处理满足逐级职责；辅助模板在同一文件内供该结构的两个调度字段复用。

### Decision: nodeAffinity 原生与抽象归一化

- requirements：`原生 Affinity map 输入`、`抽象兼容输入`、`冲突输入中断`
- choice：required 先按 map 解析，成功则直接委托 `definitions.nodeSelector`；解析失败再按 array 解析，非空 array 包裹为 `nodeSelectorTerms` 后委托；两种解析都失败时中断。preferred 逐元素读取 `preference`、`matchExpressions`、`matchFields`，并只校验 `weight` 存在性；`preference` 与任一元素级匹配字段同时存在非空取值时中断；`preference` 存在非空取值时原样传递，否则由元素级字段构造 `preference`，再与 `weight` 一并委托 `definitions.preferredSchedulingTerm`。
- rationale：原生结构是统一输出目标；`definitions.nodeSelector` 与 `definitions.preferredSchedulingTerm` 已承担必填、类型和内部字段校验，子结构不重复实现。

### Decision: pod 术语归一化与冲突

- requirements：`原生 Affinity map 输入`、`抽象兼容输入`、`冲突输入中断`
- choice：`podAffinity`、`podAntiAffinity` 的 preferred 元素以 `podAffinityTerm` 与同级术语字段互斥；`podAffinityTerm` 存在非空取值时与同级字段互斥，仅前者存在时将解析结果作为 `podAffinityTerm`，仅后者存在时将其作为 `podAffinityTerm`，两者都未提供时按必填缺失中断。required 元素原样委托 `definitions.podAffinityTerm`。
- rationale：原生容器键与抽象同级字段不能同时决定术语内容；拒绝歧义符合统一冲突规则。

### Decision: 类型收口

- requirements：`逐级职责与失败归属`、`类型与空值边界`
- choice：调度值为 array，`nodeAffinity.required` 额外允许 map；`preference`、`podAffinityTerm` 必须是 map；子结构均空时不输出；子结构类型由 `definitions.affinity` 中断，子结构内字段类型由拥有该字段的模板中断。
- rationale：归一化层只接受可唯一映射到原生结构的值，无法映射时尽早失败。

## 依赖契约

### Dependency: `base.get`

- availability：existing
- source：`templates/base/_get.tpl`
- operation：consume
- input：`list [上下文 map, 字段名]` 及既有位置参数；新增调度键读取使用默认同级 `*Alias` 识别，`definitions.affinity` 读取子结构时关闭别名，既有 weight 读取保留必填参数。
- output：YAML 字符串；字段缺失、`null` 或空标量时返回空字符串，不返回结构化 map 或 list。
- ownership：`base.get` 负责数据源优先级、叶级别名和原始取值；调用方负责解析、冲突判断与类型门禁。

### Dependency: `base.field`

- availability：existing
- source：`templates/base/_field.tpl`
- operation：consume
- input：`list [字段名, 已归一化值, "base.map" 或 "base.slice"]`。
- output：字段片段；值未生效或渲染为空时不输出。
- ownership：调用方判断字段是否生效；`base.field` 只负责按指定 map 或 slice 类型渲染。

### Dependency: `base.isFromYamlError`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- input：`fromYaml` 返回值。
- output：是否为 Helm YAML 解析错误的布尔字符串。
- ownership：只识别错误形态，不解析错误内容。

### Dependency: `base.isFromYamlArrayError`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- input：`fromYamlArray` 返回值。
- output：是否为 Helm YAML 数组解析错误的布尔字符串。
- ownership：只识别错误形态，不解析错误内容。

### Dependency: `base.env`

- availability：existing
- source：`templates/base/_env.tpl`
- operation：consume
- input：空字符串 `""`。
- output：常量 YAML map。
- ownership：`base.env` 定义常量结构与类型；本 change 继续消费 `TYPES.INT`，不新增或修改常量键。

### Dependency: `definitions.nodeSelector`

- availability：existing
- source：`templates/api-resources/Definitions/_NodeSelector.tpl`
- operation：consume
- input：包含 `nodeSelectorTerms` 的 map。
- output：`nodeSelectorTerms` 字段片段；缺失、非 array、空 array 或全部条目无效时中断。
- ownership：`definitions.nodeAffinity` 只决定原生 map 直传或抽象 array 包裹；术语内部校验由 `definitions.nodeSelector` 及其子模板负责。

### Dependency: `definitions.preferredSchedulingTerm`

- availability：existing
- source：`templates/api-resources/Definitions/_PreferredSchedulingTerm.tpl`
- operation：consume
- input：包含 `weight` 与 `preference` 的 map。
- output：`weight`、`preference` 字段片段；必填缺失、类型非法或 `preference` 渲染为空时中断。
- ownership：`definitions.nodeAffinity` 只负责把原生或抽象元素归一化为 `weight` 与 `preference`；权重范围与 `preference` 内部字段由依赖模板负责。

### Dependency: `definitions.podAffinityTerm`

- availability：existing
- source：`templates/api-resources/Definitions/_PodAffinityTerm.tpl`
- operation：consume
- input：`PodAffinityTerm` map。
- output：`PodAffinityTerm` 字段片段；内部字段非法时中断。
- ownership：`podAffinity`、`podAntiAffinity` 的 required 只透传术语本体，内部字段由依赖模板负责。

### Dependency: `definitions.weightedPodAffinityTerm`

- availability：existing
- source：`templates/api-resources/Definitions/_WeightedPodAffinityTerm.tpl`
- operation：consume
- input：包含 `weight` 与 `podAffinityTerm` 的 map。
- output：`weight`、`podAffinityTerm` 字段片段；必填缺失、类型非法或权重超范围时中断。
- ownership：`podAffinity`、`podAntiAffinity` 的 preferred 只负责术语归一化与冲突判断；权重范围与术语内部字段由依赖模板负责。

### Dependency: `definitions.affinity.schedulingTerm`

- availability：existing
- source：`templates/api-resources/Definitions/_Affinity.tpl`
- operation：remove
- input：现状 `list [子结构 map, 子结构名, 短键, 长键]`。
- output：现状 array YAML 文本。
- ownership：本 change 删除该父层归一化；短键与长键处理改由三个子结构模板各自持有。

## 代码边界

### `templates/api-resources/Definitions/_Affinity.tpl`

- access：write
- operations：`update definitions.affinity`；`remove definitions.affinity.schedulingTerm`
- writable-scopes：`definitions.affinity`、`definitions.affinity.schedulingTerm`

### `templates/api-resources/Definitions/_NodeAffinity.tpl`

- access：write
- operations：`add definitions.nodeAffinity.schedulingValue`；`update definitions.nodeAffinity`；`update definitions.nodeAffinity.matchList`
- writable-scopes：`definitions.nodeAffinity.schedulingValue`、`definitions.nodeAffinity`、`definitions.nodeAffinity.matchList`

### `templates/api-resources/Definitions/_PodAffinity.tpl`

- access：write
- operations：`add definitions.podAffinity.schedulingValue`；`update definitions.podAffinity`；`update definitions.podAffinity.termList`；`update definitions.podAffinity.weightedTermList`；`update definitions.podAffinity.weightedTerm`
- writable-scopes：`definitions.podAffinity.schedulingValue`、`definitions.podAffinity`、`definitions.podAffinity.termList`、`definitions.podAffinity.weightedTermList`、`definitions.podAffinity.weightedTerm`

### `templates/api-resources/Definitions/_PodAntiAffinity.tpl`

- access：write
- operations：`add definitions.podAntiAffinity.schedulingValue`；`update definitions.podAntiAffinity`；`update definitions.podAntiAffinity.termList`；`update definitions.podAntiAffinity.weightedTermList`；`update definitions.podAntiAffinity.weightedTerm`
- writable-scopes：`definitions.podAntiAffinity.schedulingValue`、`definitions.podAntiAffinity`、`definitions.podAntiAffinity.termList`、`definitions.podAntiAffinity.weightedTermList`、`definitions.podAntiAffinity.weightedTerm`

### `templates/api-resources/Definitions/_NodeSelector.tpl`

- access：read
- operations：`consume nodeSelectorTerms contract`

### `templates/api-resources/Definitions/_NodeSelectorTerm.tpl`

- access：read
- operations：`consume matchExpressions and matchFields contract`

### `templates/api-resources/Definitions/_PreferredSchedulingTerm.tpl`

- access：read
- operations：`consume weight and preference contract`

### `templates/api-resources/Definitions/_PodAffinityTerm.tpl`

- access：read
- operations：`consume PodAffinityTerm contract`

### `templates/api-resources/Definitions/_WeightedPodAffinityTerm.tpl`

- access：read
- operations：`consume weight and podAffinityTerm contract`

### `templates/api-resources/Core/_PodSpec.tpl`

- access：read
- operations：`consume core.podSpec affinity call site`

### `templates/base/_get.tpl`

- access：read
- operations：`consume base.get contract`

### `templates/base/_field.tpl`

- access：read
- operations：`consume base.field contract`

### `templates/base/_convert.tpl`

- access：read
- operations：`consume YAML error helper contracts`

### `templates/base/_env.tpl`

- access：read
- operations：`consume TYPES.INT constant`

## 验证设计

- 最小有效输入：在 `/tmp/sd-kube-chart/` 新建 application Chart，通过 `core.podSpec` 传入原生 `nodeAffinity`（`nodeSelectorTerms` 与 `preference`）、原生 `podAffinity` 和 `podAntiAffinity`，确认三个子结构渲染成功。
- 较完整有效输入：同一 fixture 改用 `preferred`、`required` 短键与元素级 `matchExpressions`、`matchFields`、术语字段，确认归一化输出与原生输入等价。
- 关键失败输入：短键与长键并存、`preference` 与元素级匹配字段并存、`podAffinityTerm` 与元素级术语字段并存、`nodeAffinity.required` 为标量、子结构不是 map；断言渲染中断且错误归属对应模板。
- 真实依赖与 fixture：`base.*` 与 `definitions.*` 使用仓库真实实现；fixture 只提供 `core.podSpec` 所需的最小 `containers`，不提供被修改模板的同名替身。
