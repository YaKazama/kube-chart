# 收束 affinity 模板的同构重复设计

## 技术目标

- capability：`definitions.nodeAffinity`、`definitions.podAffinity`、`definitions.podAntiAffinity`、`definitions.preferredSchedulingTerm`、`definitions.weightedPodAffinityTerm`
- artifact-type：Helm library Chart 命名模板
- target：`templates/base/_k8s.tpl`、`templates/api-resources/Definitions/_NodeAffinity.tpl`、`templates/api-resources/Definitions/_PodAffinity.tpl`、`templates/api-resources/Definitions/_PodAntiAffinity.tpl`、`templates/api-resources/Definitions/_PreferredSchedulingTerm.tpl`、`templates/api-resources/Definitions/_WeightedPodAffinityTerm.tpl`

## 设计决策

### Decision: 短/长键折叠下沉 base

- requirements：`affinity 调度输入与输出保持不变`、`pod 术语数组的失败消息归属`
- choice：在 `templates/base/_k8s.tpl` 新增 `base.schedulingValue`，入参 `dict "context" ... "short" ... "long" ... "owner" ...`；两次 `base.get` 取值并 `trim`，短键与长键同时非空时以 `[<owner>]` 前缀中断，否则返回唯一非空原始 YAML 字符串。
- rationale：`definitions.nodeAffinity`、`definitions.podAffinity`、`definitions.podAntiAffinity` 的三份实现逐行同构，仅失败前缀不同；base 只知道短/长键与 owner，不感知字段语义。

### Decision: 术语数组渲染下沉 base

- requirements：`affinity 调度输入与输出保持不变`、`pod 术语数组的失败消息归属`
- choice：在 `templates/base/_k8s.tpl` 新增 `base.arrayField`，入参 `dict "context" ... "short" ... "long" ... "template" ... "normalize" ... "owner" ...`；经 `base.schedulingValue` 取值，非空时 `fromYamlArray`，元素必须为 map，空 map 与 null 跳过；`normalize` 非空时先归一化，结果经 `fromYaml` 恢复并排除解析错误后再委托 `template`；返回已渲染元素组成的 YAML list 文本，不输出字段、不调用 `base.field`，由调用方解析后用 `base.field` + `base.slice` 渲染；失败消息统一为 `[<owner>] <long>: ...`、`[<owner>] <long>[<index>]: ...` 或归一化/子模板返回非法 YAML 的对应消息。
- rationale：`termList` 与 `weightedTermList` 只差一个 normalize 步骤；合并为一个助手后覆盖 preferred 与 required 四个调用点。

### Decision: 权重字段与术语字段下沉 base

- requirements：`affinity 调度输入与输出保持不变`
- choice：在 `templates/base/_k8s.tpl` 新增 `base.weightField` 与 `base.termField`。`base.weightField` 以 `base.get` 必填取值，剥离 YAML 标量引号后交 `base.int` 归一化，再由 `base.int.range` 校验 1-100，返回整数值，不调用 `base.field`。`base.termField` 以 `base.get` 必填取值、`fromYaml`、`base.isFromYamlError`、委托 `template`，返回术语结构渲染后的 YAML map，不调用 `base.field`；`definitions.preferredSchedulingTerm` 传 `requireNonEmpty=true`，`definitions.weightedPodAffinityTerm` 传 `false`。两个主模板按各自现有字段顺序调用两个助手，并用 `base.field` 渲染返回数据。
- rationale：两个结构的 weight 与 term 处理只有字段名、子模板和空输出检查不同；拆成两个单字段助手可以保留各自的 API 字段顺序，避免增加 order 参数。

### Decision: pod preferred 元素归一化留在 Definitions

- requirements：`affinity 调度输入与输出保持不变`、`pod 术语数组的失败消息归属`
- choice：把原 `definitions.podAffinity.weightedTerm` 与 `definitions.podAntiAffinity.weightedTerm` 合并为 `templates/api-resources/Definitions/_WeightedPodAffinityTerm.tpl` 中的 `definitions.weightedPodAffinityTerm.normalize`，入参 `list [term, kind, index, owner]`；保留 weight 必填与整数归一化、`podAffinityTerm` 与元素级术语字段互斥、返回恒含 `weight` 与 `podAffinityTerm` 的 YAML map 等现有行为，失败消息使用 owner。
- rationale：该逻辑含 `weight`、`podAffinityTerm` 具体字段语义，放 base 会让 base 感知具体 API 结构；`_WeightedPodAffinityTerm.tpl` 是该结构的 owner，且不依赖 pod/anti 主模板，不形成 include 回环。

### Decision: 删除旧 helper 并收敛调用点

- requirements：`affinity 调度输入与输出保持不变`、`pod 术语数组的失败消息归属`
- choice：删除 `definitions.nodeAffinity.schedulingValue`、`definitions.podAffinity.schedulingValue`、`definitions.podAffinity.termList`、`definitions.podAffinity.weightedTermList`、`definitions.podAffinity.weightedTerm`、`definitions.podAntiAffinity.schedulingValue`、`definitions.podAntiAffinity.termList`、`definitions.podAntiAffinity.weightedTermList`、`definitions.podAntiAffinity.weightedTerm`；`definitions.nodeAffinity` 直接调用 `base.schedulingValue`，`definitions.podAffinity` 与 `definitions.podAntiAffinity` 直接调用 `base.arrayField`，最终字段由主模板用 `base.field` 渲染。
- rationale：旧名称已属于发布契约，本 change 通过 `remove` 操作迁移；收束后每类逻辑只保留一份实现。

## 依赖契约

### Dependency: `base.get`

- availability：`existing`
- source：`templates/base/_get.tpl`
- operation：`consume`
- input：`list [上下文, 点分路径, 强制类型, 合并模式, 必填, 别名, 调试]`；`base.schedulingValue` 使用默认别名与非必填，`base.weightField` 与 `base.termField` 使用必填，`definitions.weightedPodAffinityTerm.normalize` 的 weight/term 使用非必填并自行判空。
- output：YAML 字符串；字段缺失、`null` 或空标量时返回空字符串或按必填中断。
- ownership：`base.get` 负责数据源优先级、叶级别名与原始取值；调用方负责冲突判断、解析与类型门禁。

### Dependency: `base.field`

- availability：`existing`
- source：`templates/base/_field.tpl`
- operation：`consume`
- input：`list [字段名, 已归一化值, "base.slice" | "base.map" | "base.int"]`。
- output：字段片段；值未生效或渲染为空时不输出。
- ownership：字段生效判断与调用由 `definitions.*` 消费方负责，`base.field` 只负责按指定类型渲染；`base.arrayField`、`base.weightField`、`base.termField` 只返回数据，不调用 `base.field`。

### Dependency: `base.int`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：int、int64、无小数 float64 或整数字符串。
- output：整数文本；小数、布尔、map、list 等非法输入中断。
- ownership：`base.int` 负责整数形态归一化；调用方负责取值与范围。

### Dependency: `base.int.range`

- availability：`existing`
- source：`templates/base/_validate.tpl`
- operation：`consume`
- input：`list [数值, 最小值, 最大值]`。
- output：闭区间内的数值；越界或类型非法时中断。
- ownership：`base.int.range` 负责范围校验；`base.weightField` 只传入 1 与 100。

### Dependency: `base.env`

- availability：`existing`
- source：`templates/base/_env.tpl`
- operation：`consume`
- input：空字符串 `""`，经 `fromYaml` 恢复常量 map。
- output：常量 map；本 change 读取 `SYS.YAML_QUOTED`。
- ownership：`base.env` 维护常量；调用方只读取已存在的键。

### Dependency: `base.isFromYamlError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`fromYaml` 返回值。
- output：布尔字符串。
- ownership：只识别错误形态，不解析错误内容。

### Dependency: `base.isFromYamlArrayError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`fromYamlArray` 返回值。
- output：布尔字符串。
- ownership：只识别错误形态，不解析错误内容。

### Dependency: `definitions.nodeSelectorTerm`

- availability：`existing`
- source：`templates/api-resources/Definitions/_NodeSelectorTerm.tpl`
- operation：`consume`
- input：NodeSelectorTerm map。
- output：术语字段片段；无有效内容时为空字符串，非法输入中断。
- ownership：`definitions.preferredSchedulingTerm` 只决定委托时机；术语内部字段由依赖模板负责。

### Dependency: `definitions.podAffinityTerm`

- availability：`existing`
- source：`templates/api-resources/Definitions/_PodAffinityTerm.tpl`
- operation：`consume`
- input：PodAffinityTerm map。
- output：术语字段片段；`topologyKey` 缺失或内部字段非法时中断。
- ownership：`definitions.weightedPodAffinityTerm` 与 pod/anti required 只透传术语本体；术语内部字段由依赖模板负责。

### Dependency: `definitions.weightedPodAffinityTerm`

- availability：`existing`
- source：`templates/api-resources/Definitions/_WeightedPodAffinityTerm.tpl`
- operation：`consume`
- input：包含 `weight` 与 `podAffinityTerm` 的 map。
- output：`podAffinityTerm` 与 `weight` 字段片段；必填缺失、类型非法或权重超范围时中断。
- ownership：pod/anti preferred 只负责元素归一化与委托；权重范围与术语内部字段由依赖模板负责。

## 代码边界

### `templates/base/_k8s.tpl`

- access：`write`
- operations：`add base.schedulingValue`、`add base.arrayField`、`add base.weightField`、`add base.termField`
- writable-scopes：`base.schedulingValue`、`base.arrayField`、`base.weightField`、`base.termField`

### `templates/api-resources/Definitions/_NodeAffinity.tpl`

- access：`write`
- operations：`update definitions.nodeAffinity`、`remove definitions.nodeAffinity.schedulingValue`
- writable-scopes：`definitions.nodeAffinity`、`definitions.nodeAffinity.schedulingValue`

### `templates/api-resources/Definitions/_PodAffinity.tpl`

- access：`write`
- operations：`update definitions.podAffinity`、`remove definitions.podAffinity.schedulingValue`、`remove definitions.podAffinity.termList`、`remove definitions.podAffinity.weightedTermList`、`remove definitions.podAffinity.weightedTerm`
- writable-scopes：`definitions.podAffinity`、`definitions.podAffinity.schedulingValue`、`definitions.podAffinity.termList`、`definitions.podAffinity.weightedTermList`、`definitions.podAffinity.weightedTerm`

### `templates/api-resources/Definitions/_PodAntiAffinity.tpl`

- access：`write`
- operations：`update definitions.podAntiAffinity`、`remove definitions.podAntiAffinity.schedulingValue`、`remove definitions.podAntiAffinity.termList`、`remove definitions.podAntiAffinity.weightedTermList`、`remove definitions.podAntiAffinity.weightedTerm`
- writable-scopes：`definitions.podAntiAffinity`、`definitions.podAntiAffinity.schedulingValue`、`definitions.podAntiAffinity.termList`、`definitions.podAntiAffinity.weightedTermList`、`definitions.podAntiAffinity.weightedTerm`

### `templates/api-resources/Definitions/_PreferredSchedulingTerm.tpl`

- access：`write`
- operations：`update definitions.preferredSchedulingTerm`
- writable-scopes：`definitions.preferredSchedulingTerm`

### `templates/api-resources/Definitions/_WeightedPodAffinityTerm.tpl`

- access：`write`
- operations：`update definitions.weightedPodAffinityTerm`、`add definitions.weightedPodAffinityTerm.normalize`
- writable-scopes：`definitions.weightedPodAffinityTerm`、`definitions.weightedPodAffinityTerm.normalize`

### `templates/api-resources/Definitions/_Affinity.tpl`

- access：`read`
- operations：`consume definitions.affinity call sites`

### `templates/api-resources/Core/_PodSpec.tpl`

- access：`read`
- operations：`consume core.podSpec affinity call site`

### `templates/api-resources/Definitions/_PodAffinityTerm.tpl`

- access：`read`
- operations：`consume PodAffinityTerm contract`

### `templates/api-resources/Definitions/_NodeSelectorTerm.tpl`

- access：`read`
- operations：`consume NodeSelectorTerm contract`

### `templates/base/_get.tpl`

- access：`read`
- operations：`consume base.get contract`

### `templates/base/_field.tpl`

- access：`read`
- operations：`consume base.field contract`

### `templates/base/_types.tpl`

- access：`read`
- operations：`consume base.int contract`

### `templates/base/_validate.tpl`

- access：`read`
- operations：`consume base.int.range contract`

### `templates/base/_convert.tpl`

- access：`read`
- operations：`consume YAML error helper contracts`

### `templates/base/_env.tpl`

- access：`read`
- operations：`consume SYS.YAML_QUOTED constant`

## 验证设计

- 最小有效输入：在 `/tmp/sd-kube-chart/` 新建最小 application Chart，通过 `core.podSpec` 提供 `containers`，并分别提供 nodeAffinity、podAffinity、podAntiAffinity 的 preferred 与 required，以及 preferredSchedulingTerm、weightedPodAffinityTerm 所需的 weight 与术语字段，确认五个能力均渲染成功。
- 较完整有效输入：使用长键、同级 `*Alias`、元素级 `matchExpressions`/`matchFields` 与元素级 pod 术语字段，确认归一化输出与原生输入等价；确认 `preferredSchedulingTerm` 的 weight/preference 顺序与 `weightedPodAffinityTerm` 的 podAffinityTerm/weight 顺序保持不变。
- 关键失败输入：短键与长键并存、术语字段不是数组、数组元素不是 map、weight 缺失/非整数/超出 1-100、`podAffinityTerm` 与元素级术语字段并存、子模板返回非法 YAML；断言中断条件不变，pod/podAnti 消息前缀为对应 owner 模板名并包含字段路径。
- 公共 helper 边界：确认 `base.arrayField` 返回 YAML list 数据、`base.weightField` 返回整数值、`base.termField` 返回 YAML map；`base/_k8s.tpl` 新增 helper 不调用 `base.field`，最终字段只在 `definitions.*` 消费方渲染。
- 真实依赖与 fixture：`base.*` 与 `definitions.*` 使用仓库真实实现；fixture 只提供 `core.podSpec` 所需的最小 `containers`，不提供被修改模板的同名替身。
