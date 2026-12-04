# definitions.podFailurePolicy 与 JobSpec 委托收束设计

## 技术目标

- capability：`definitions.podFailurePolicy`
- artifact-type：Kubernetes 结构命名模板
- target：`templates/api-resources/Definitions/_PodFailurePolicy.tpl`

- capability：`batch.jobSpec` 的 `podFailurePolicy`、`successPolicy`、`selector` 段
- artifact-type：Helm 命名模板（Kubernetes 资源 spec 片段）
- target：`templates/api-resources/Batch/_JobSpec.tpl` 中的 `batch.jobSpec`

## 设计决策

### Decision: rules 取值与数量边界

- requirements：`definitions.podFailurePolicy 字段渲染`
- choice：以 `include "base.get" (list . "rules" (dict "required" true)) | fromYamlArray` 取值，别名 `rulesAlias` 由 `base.get` 默认识别；`base.isFromYamlArrayError` 命中时以 `[definitions.podFailurePolicy] rules: must be array type` 中断；恢复后仅在 `gt (len $rules) 20` 时以 `rules: must contain 1-20 items, got '<n>'` 中断；缺失、`null` 与空数组由 `base.get` 必填模式中断。
- rationale：v1.36 API 规定 `rules` 必填且最多 20 个元素；必填模式已覆盖缺失与空数组，本层不重复判空；数量上限的错误形态与 `definitions.containerRestartRuleOnExitCodes` 的 `values` 一致。

### Decision: 逐项委托与非空输出

- requirements：`definitions.podFailurePolicy 字段渲染`
- choice：`range` 逐项对恢复后的元素做 `kindIs "map"` 判定，非 map 以 `rules[<i>]: must be map type, got '<kind>'` 中断；以元素本体为上下文委托 `definitions.podFailurePolicyRule`，先排除 `base.isFromYamlError` 命中的结果，再对空内容以 `rules[<i>]: definitions.podFailurePolicyRule returned empty output` 中断，非空 map 按输入顺序追加；最终以 `base.field` 与 `base.slice` 输出 `rules`。
- rationale：`rules` 的每项是 API 定义的必填结构（`action` 必填），空内容无法构成有效规则，静默丢弃会改变策略语义；`definitions.labelSelector` 对必需结构列表采用同样的逐项非空校验。恢复后的元素是本次解析产物，只读透传，不需要 `mustDeepCopy`。

### Decision: 三段委托改为解析后判定

- requirements：`batch.jobSpec 子模板委托`
- choice：删除 `_<field>Raw` 中间变量与解析前的 `if` 预检，直接 `include "base.get" (list . "<field>") | fromYaml`；`base.isFromYamlError` 命中时以 `[batch.jobSpec] <field>: must be map type` 中断；恢复结果非空时委托子模板，子模板结果经 `base.isFromYamlError` 检查后非空才以 `base.field` 与 `base.map` 输出。
- rationale：核心能力契约禁止以 `fromYaml` 结果是否为空判断类型，禁止在解析前重复检查原始空输出；`core.persistentVolumeClaimSpec` 的 `dataSource`、`dataSourceRef`、`resources`、`selector` 是相同写法的既有前例。

### Decision: 空 map 省略字段

- requirements：`batch.jobSpec 子模板委托`
- choice：三个字段恢复结果为空 map 时省略字段，不调用子模板。
- rationale：Helm 4.2.2 把空输出、`null` 与 `{}` 都恢复为空 map，三者无法区分；省略与 Kubernetes API 默认值语义一致，也避免对未提供内容的字段触发子模板必填校验。

### Decision: podFailurePolicy 依赖切换为真实实现

- requirements：`batch.jobSpec 子模板委托`
- choice：`batch.jobSpec` 的 `definitions.podFailurePolicy` 依赖从占位切换为本 change 新增的真实实现；`definitions.successPolicy` 保持 unavailable，验证时仍使用同名 fixture。
- rationale：本 change 负责新增 `definitions.podFailurePolicy`；`definitions.podFailurePolicyRule` 与 `definitions.successPolicy` 维持仅名称占位。

## 依赖契约

### Dependency: `base.get`

- availability：`existing`
- source：`templates/base/_get.tpl`
- operation：`consume`
- input：`list <上下文> "rules" (dict "required" true)`；`batch.jobSpec` 中为 `list <上下文> "podFailurePolicy"`、`"successPolicy"`、`"selector"`。
- output：YAML 字符串；必填路径缺失或为空时中断，可选路径未命中时为空输出。
- ownership：依赖层负责数据源优先级、别名识别、必填校验与序列化；本层负责 YAML 恢复、数量与结构校验、空值省略与渲染。

### Dependency: `base.isFromYamlError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：任意 `fromYaml` 返回值。
- output：字符串布尔，仅错误 map 返回 `"true"`。
- ownership：只识别 Helm 的 `fromYaml` 错误形态；本层负责失败消息与后续分支。

### Dependency: `base.isFromYamlArrayError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：任意 `fromYamlArray` 返回值。
- output：字符串布尔，仅 Helm 数组解析错误前缀返回 `"true"`。
- ownership：只识别 Helm 的 `fromYamlArray` 错误形态；本层负责失败消息与后续分支。

### Dependency: `base.field`

- availability：`existing`
- source：`templates/base/_field.tpl`
- operation：`consume`
- input：`list "rules" <已恢复并渲染的规则列表> "base.slice"`；`batch.jobSpec` 中为 `list "<field>" <已恢复 map> "base.map"`。
- output：带缩进的单字段 YAML；渲染模板类型非法时中断。
- ownership：只负责字段序列化；本层负责字段生效条件与错误上下文。

### Dependency: `base.slice`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：`PodFailurePolicyRule` map 列表。
- output：列表 YAML 文本；非 slice 输入中断。
- ownership：提供最终类型门禁与整数值归一化；本层负责先排除解析错误。

### Dependency: `base.map`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：已恢复的非空 map。
- output：map YAML 文本；非 map 输入中断。
- ownership：提供最终类型门禁；本层负责先排除解析错误。

### Dependency: `definitions.podFailurePolicy`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`podFailurePolicy` 字段恢复后的非空原生 map。
- output：含 `rules` 的 PodFailurePolicy 字段片段 map；非法输入中断。
- ownership：本 change 在 `templates/api-resources/Definitions/_PodFailurePolicy.tpl` 新增；`batch.jobSpec` 只负责 map 恢复、空值省略与委托。

### Dependency: `definitions.podFailurePolicyRule`

- availability：`unavailable`
- source：无
- operation：`consume`
- input：`rules` 中单个已恢复的 map 元素。
- output：可解析为非空 map 的 PodFailurePolicyRule 字段片段；当前 `define` 不存在，真实调用会中断渲染。
- ownership：规则内部结构与字段由后续 change 实现；本 change 只负责元素类型门禁、调用、非空校验与结果收集。

### Dependency: `definitions.labelSelector`

- availability：`existing`
- source：`templates/api-resources/Definitions/_LabelSelector.tpl`
- operation：`consume`
- input：`selector` 字段恢复后的非空原生 map。
- output：LabelSelector 字段片段 map；必填缺失或非法输入中断。
- ownership：依赖层负责 `matchExpressions` 简写归一化与 `matchLabels` 校验渲染；本层负责 map 恢复、空值省略与渲染。

### Dependency: `definitions.successPolicy`

- availability：`unavailable`
- source：无
- operation：`consume`
- input：`successPolicy` 字段恢复后的非空原生 map。
- output：SuccessPolicy 字段片段 map；本 change 不提供实现。
- ownership：由后续 change 实现；本层只负责 map 恢复、空值省略与渲染。

### Dependency: `core.podTemplateSpec`

- availability：`existing`
- source：`templates/api-resources/Core/_PodTemplateSpec.tpl`
- operation：`consume`
- input：`batch.jobSpec` 当前上下文 `.`，只读透传。
- output：PodTemplateSpec 字段片段 map；无可渲染内容时为空输出，非法输入中断。
- ownership：依赖层负责 `metadata` 与 `spec` 渲染；本层负责必填校验与字段输出。

## 代码边界

### `templates/api-resources/Definitions/_PodFailurePolicy.tpl`

- access：`write`
- operations：`add` `define "definitions.podFailurePolicy"` 与整体契约注释。
- writable-scopes：新建文件的全部内容。

### `templates/api-resources/Batch/_JobSpec.tpl`

- access：`write`
- operations：`update` `podFailurePolicy`、`selector`、`successPolicy` 三个字段段，删除 `_<field>Raw` 中间变量与解析前预检，改为恢复后判定；同步整体契约注释与三个字段注释中对应的说明。
- writable-scopes：`batch.jobSpec` 中 `podFailurePolicy`、`selector`、`successPolicy` 三个处理闭环，以及文件级契约注释中与这三个字段相关的条目。

### `templates/base/_get.tpl`

- access：`read`
- operations：`consume` `base.get`。

### `templates/base/_convert.tpl`

- access：`read`
- operations：`consume` `base.isFromYamlError`、`base.isFromYamlArrayError`。

### `templates/base/_field.tpl`

- access：`read`
- operations：`consume` `base.field`。

### `templates/base/_types.tpl`

- access：`read`
- operations：`consume` `base.map`、`base.slice`。

### `templates/api-resources/Definitions/_LabelSelector.tpl`

- access：`read`
- operations：`consume` `definitions.labelSelector`。

### `templates/api-resources/Core/_PodTemplateSpec.tpl`

- access：`read`
- operations：`consume` `core.podTemplateSpec`。

## 验证设计

- 在 `/tmp/sd-kube-chart/` 新建最小 application Chart，加载两个 write boundary、真实 `base.*`、`definitions.labelSelector`、`core.podTemplateSpec`，并为 `definitions.podFailurePolicyRule` 与 `definitions.successPolicy` 提供同名 fixture；fixture 只证明调用方行为，不证明其内部结构实现。
- `definitions.podFailurePolicy` 最小有效：`rules` 提供 1 个元素且 fixture 返回 map 时，输出只含 `rules`。
- 较完整有效：3 个元素验证顺序，20 个元素验证上限内可渲染。
- 关键失败：`rules` 缺失、`null`、`[]`、string、map、21 个元素、元素为 string 或 array、fixture 返回空输出、fixture 返回非法 YAML，均以 `[definitions.podFailurePolicy] rules` 前缀中断。
- `batch.jobSpec` 委托：三个字段分别提供 map 时输出对应子模板结果；缺失、`null` 与显式 `{}` 时均省略且不失败；string 或 array 时以 `[batch.jobSpec] <字段>` 中断；`selector` fixture 与 `successPolicy` fixture 返回空输出时省略、返回非法 YAML 时中断。
- `definitions.podFailurePolicy` 在 `batch.jobSpec` 场景中使用真实实现，验证 `podFailurePolicy` 字段按 `rules` 输出。
- 静态检查两个 write boundary 的注释位置、空白、冲突标记与文件末尾换行；本 change 不声明完整 Chart 发布检查。
