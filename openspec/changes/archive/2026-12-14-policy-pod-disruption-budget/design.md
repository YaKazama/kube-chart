# policy.podDisruptionBudget 设计

## 技术目标

- capability：`policy.podDisruptionBudget`
- artifact-type：Helm library Chart 命名模板（顶层资源模板与结构模板）
- target：`templates/api-resources/Policy/_PodDisruptionBudget.tpl` 与 `templates/api-resources/Policy/_PodDisruptionBudgetSpec.tpl`

## 设计决策

### Decision: 资源模板与结构模板分文件

- requirements：`PodDisruptionBudget 资源身份与 metadata`、`预算字段互斥与 IntOrString 归一化`
- choice：`_PodDisruptionBudget.tpl` 定义 `policy.podDisruptionBudget`，固定资源身份与 `metadata`，并透传当前上下文委托 `policy.podDisruptionBudgetSpec`；`_PodDisruptionBudgetSpec.tpl` 定义 `policy.podDisruptionBudgetSpec`，只输出 `maxUnavailable`、`minAvailable`、`selector`、`unhealthyPodEvictionPolicy`。资源模板校验 metadata 的解析错误、非空与含 `name` 后输出，spec 子模板校验解析错误后无条件渲染 `spec`：互斥规则保证其必非空，不增加判空分支。名称缺失的主失败来自 `base.name`，本层 `hasKey name` 断言覆盖 `generateName` 路径。
- rationale：`openspec/rules/helm-templates.md` 要求资源文件与结构文件对齐 Kind 和结构名、命名空间使用 `<小写 API 组>.<能力>`，且库模板不输出 `---`、Hooks 或 `status`；status 属非目标，因此本 change 只产生两个文件。

### Decision: 预算字段存在性按 base.get 输出判定

- requirements：`预算字段互斥与 IntOrString 归一化`
- choice：分别经 `base.get`（默认别名与默认 `allowEmpty`）读取 `maxUnavailable` 与 `minAvailable`，以去除首尾空白后的文本是否为空判定是否设置；两者皆空或皆非空时 `fail`；已设置值经 `base.scalar.rollingUpdate` 归一化、按 `APPS.ROLLING_UPDATE.MAX_UNAVAILABLE` 校验，再由 `base.field` 与 `base.rollingUpdate` 渲染。
- rationale：`base.get` 已覆盖多数据源与 `*Alias`，并把 `null`、空字符串折叠为未命中；`0` 序列化为非空文本，可区分「显式 0」与「缺失」；复用既有常量与渲染模板，避免重复定义百分比范围与类型转换。

### Decision: selector 以 kindIs 补齐显式空对象

- requirements：`selector 的缺失与空选择器语义`
- choice：`base.get` 输出经 `fromYaml` 恢复并先排除解析错误；恢复结果非空时委托 `definitions.labelSelector`，其输出恒为非空 map，只检查解析错误后以 `base.map` 渲染；恢复结果为空 map 时，仅在直接上下文 `selector` 为 map（`kindIs "map"`）的情况下以 `base.map` 输出空对象。
- rationale：`base.get` 把缺失、`null` 与空字符串折叠为空输出，显式 `{}` 与缺失经 `fromYaml` 均恢复为空 map，因此需要 `kindIs "map" .selector` 补一位存在性信息；`base.get` 返回文本被 core-capabilities 禁止用于判断集合空值。`definitions.labelSelector` 要求非空 `matchLabels`，无法表达官方定义的空选择器。

### Decision: unhealthyPodEvictionPolicy 只做枚举归一化

- requirements：`unhealthyPodEvictionPolicy 枚举归一化`
- choice：经 `base.string.normalize` 解码并 trim，非空时用 `base.string.enum` 归一化为 `AlwaysAllow` 或 `IfHealthyBudget`，再交 `base.field` 以官方允许值列表做大小写敏感校验；缺失或 `null` 时不输出。
- rationale：官方默认行为即 `IfHealthyBudget`，省略可让 API 应用默认值；归一化与最终校验必须分离，禁止把非官方拼写直接输出。

## 依赖契约

### Dependency: `definitions.objectMeta`

- availability：existing
- source：`templates/api-resources/Definitions/_ObjectMeta.tpl`
- operation：consume
- input：可写 map 上下文，含 `_kind`、`_rkind` 与 `name`、`fullname`、`namespace`、`labels`、`annotations` 等标准元数据字段。
- output：可嵌入 `metadata` 下的 YAML 字段片段；名称缺失、类型非法或无法解析时中断。
- ownership：名称、namespace、标签与注解的取值、校验与渲染由该模板收口；本层只校验输出可解析、非空且含 `name`。

### Dependency: `definitions.labelSelector`

- availability：existing
- source：`templates/api-resources/Definitions/_LabelSelector.tpl`
- operation：consume
- input：非空 LabelSelector 对象，含 `matchExpressions`、`matchLabels`。
- output：LabelSelector YAML 字段片段；`matchLabels` 缺失或为空时中断。
- ownership：选择器表达式归一化与枚举校验由该模板收口；本层只负责空对象与缺失分支。

### Dependency: `base.get`

- availability：existing
- source：`templates/base/_get.tpl`
- operation：consume
- input：`list [上下文, 字段路径]`，使用默认别名与默认 `allowEmpty`。
- output：YAML 字符串；缺失、`null` 与空字符串输出空内容。
- ownership：多数据源取值、别名识别与空值折叠由该模板负责；本层只按文本是否为空判定字段是否设置。

### Dependency: `base.field`

- availability：existing
- source：`templates/base/_field.tpl`
- operation：consume
- input：`list [key, value, 渲染模板, (允许值列表)]`。
- output：单字段 YAML 片段；渲染结果为空时不输出。
- ownership：缩进、块标量与枚举校验的最终输出由该模板负责。

### Dependency: `base.map`

- availability：existing
- source：`templates/base/_types.tpl`
- operation：consume
- input：任意 map，含空 map。
- output：YAML 文本，空 map 输出 `{}`；非 map 中断。
- ownership：map 类型门禁与整数值 float64 归一化由该模板负责。

### Dependency: `base.string.normalize`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- input：`base.get` 返回的 YAML 标量文本。
- output：字符串；空输入输出空字符串，非 string 标量中断。
- ownership：标量解码与引号剥离由该模板负责。

### Dependency: `base.string.enum`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- input：`list [待归一化字符串, 允许值列表]`。
- output：允许值列表中的官方拼写；未命中时中断。
- ownership：大小写不敏感归一化由该模板负责；`trim` 与最终校验由本层负责。

### Dependency: `base.scalar.rollingUpdate`

- availability：existing
- source：`templates/base/_scalar.tpl`
- operation：consume
- input：`base.get` 返回的标量文本。
- output：整数或百分比文本；非法标量中断。
- ownership：YAML 标量解码与整数文本归一化由该模板负责；取值范围由本层校验。

### Dependency: `base.rollingUpdate`

- availability：existing
- source：`templates/base/_k8s.tpl`
- operation：consume
- input：int、int64、无小数 float64 或 `IntOrString` 字符串。
- output：int 或百分比字符串；非法形态中断。
- ownership：最终渲染前的类型与形态校验由该模板负责；本层只传入已归一化文本。

### Dependency: `base.isFromYamlError`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- input：`fromYaml` 返回值。
- output：布尔字符串。
- ownership：只识别 Helm 解析错误形态，不解析错误内容。

### Dependency: `base.env`

- availability：existing
- source：`templates/base/_env.tpl`
- operation：consume
- input：任意占位值。
- output：常量 Map，含 `APPS.ROLLING_UPDATE.MAX_UNAVAILABLE`。
- ownership：常量定义由该模板负责；本层只读取该键做范围校验，不新增重复常量。

## 代码边界

### `templates/api-resources/Policy/_PodDisruptionBudget.tpl`

- access：write
- operations：新增 `policy.podDisruptionBudget`，渲染 `apiVersion`、`kind`、`metadata` 与 `spec`。
- writable-scopes：整个新增文件，仅含 `policy.podDisruptionBudget`。

### `templates/api-resources/Policy/_PodDisruptionBudgetSpec.tpl`

- access：write
- operations：新增 `policy.podDisruptionBudgetSpec`，渲染 `maxUnavailable`、`minAvailable`、`selector`、`unhealthyPodEvictionPolicy`。
- writable-scopes：整个新增文件，仅含 `policy.podDisruptionBudgetSpec`。

### `templates/api-resources/Definitions/_ObjectMeta.tpl`

- access：read
- operations：调用 `definitions.objectMeta` 渲染 metadata。

### `templates/api-resources/Definitions/_LabelSelector.tpl`

- access：read
- operations：调用 `definitions.labelSelector` 渲染非空选择器。

### `templates/base/_get.tpl`

- access：read
- operations：调用 `base.get` 读取四个 spec 字段与 metadata 输入。

### `templates/base/_field.tpl`

- access：read
- operations：调用 `base.field` 输出 `metadata`、`spec` 与各 spec 字段。

### `templates/base/_types.tpl`

- access：read
- operations：调用 `base.map` 输出 metadata、spec 与空选择器 map。

### `templates/base/_convert.tpl`

- access：read
- operations：调用 `base.string.normalize`、`base.string.enum` 与 `base.isFromYamlError`。

### `templates/base/_scalar.tpl`

- access：read
- operations：调用 `base.scalar.rollingUpdate` 归一化预算字段。

### `templates/base/_k8s.tpl`

- access：read
- operations：调用 `base.rollingUpdate` 渲染预算字段。

### `templates/base/_env.tpl`

- access：read
- operations：读取 `APPS.ROLLING_UPDATE.MAX_UNAVAILABLE` 常量。

## 验证设计

- 最小有效输入：`name` 与 `maxUnavailable: 1`，断言输出顺序为 `apiVersion`、`kind`、`metadata`、`spec`，且无 `selector`、`status`。
- 较完整有效输入：`metadata` 全字段、`minAvailable: "50%"`、`selector.matchLabels`、`unhealthyPodEvictionPolicy: alwaysallow`，断言顺序为 `minAvailable`、`selector`、`unhealthyPodEvictionPolicy` 且枚举归一化为 `AlwaysAllow`。
- 选择器边界：上下文直接提供 `selector: {}` 输出空 map，缺失 `selector` 不输出该字段；仅 `.Values` 提供的空 map 按未设置处理。
- 关键失败：两者皆缺失、两者同时设置、`-1`、`150%`、`1.5`、`abc`、`selector: "x"`、`unhealthyPodEvictionPolicy: Never`、缺少 `name`（失败信息包含 `name`，含仅提供 `generateName` 的路径）。
- 真实依赖：`definitions.objectMeta`、`definitions.labelSelector` 与全部 `base.*` 使用真实实现；fixture 只构造调用上下文，不替换被依赖模板。
