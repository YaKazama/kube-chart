# batch.jobSpec 设计

## 技术目标

- capability：`batch.jobSpec`
- artifact-type：Kubernetes 结构命名模板
- target：`templates/api-resources/Batch/_JobSpec.tpl`

## 设计决策

### Decision: 上下文与字段顺序

- requirements：`batch.jobSpec 字段渲染`
- choice：以父模板透传的 `.` 为上下文，通过 `base.get` 从当前上下文直接读取字段（不要求嵌套 `spec` 键），按本地 v1.36 API 参考的 `JobSpec v1 batch` 字段表顺序逐个实现 `activeDeadlineSeconds`、`backoffLimit`、`backoffLimitPerIndex`、`completionMode`、`completions`、`managedBy`、`manualSelector`、`maxFailedIndexes`、`parallelism`、`podFailurePolicy`、`podReplacementPolicy`、`selector`、`successPolicy`、`suspend`、`template`、`ttlSecondsAfterFinished`；可选字段缺失不输出，显式 `0` 照常输出。
- rationale：draft 要求 API 文档顺序与 `.` 上下文；字段顺序与 `batch.cronJobSpec` 采用的 API 参考表顺序一致。

### Decision: 枚举字段

- requirements：`batch.jobSpec 字段渲染`
- choice：`completionMode` 使用 `NonIndexed`、`Indexed`，`podReplacementPolicy` 使用 `Failed`、`TerminatingOrFailed`；两者经 `base.string.normalize` 与 `trim` 后由 `base.string.enum` 归一化，再由 `base.field` 按允许值列表渲染。
- rationale：工程规则要求枚举大小写不敏感归一化并按官方拼写校验；缺失时不输出，由 API 默认值生效。

### Decision: 整数字段

- requirements：`batch.jobSpec 字段渲染`
- choice：`activeDeadlineSeconds` 经 `base.int` 与 `base.int.range` 校验 `>= 1`；`backoffLimit`、`backoffLimitPerIndex`、`completions`、`maxFailedIndexes`、`parallelism`、`ttlSecondsAfterFinished` 校验 `0..2147483647`；全部以 `base.int` 渲染。
- rationale：官方类型分别为 int64 正整数与 int32 非负整数；与 `batch.cronJobSpec` 的数值处理一致。

### Decision: 布尔字段

- requirements：`batch.jobSpec 字段渲染`
- choice：`manualSelector` 与 `suspend` 只接受 `true`/`false` 文本，缺失不输出，以 `base.bool` 渲染。
- rationale：与 `batch.cronJobSpec.suspend` 和 `apps.deploymentSpec.paused` 的处理一致。

### Decision: managedBy 校验

- requirements：`batch.jobSpec 字段渲染`
- choice：在 `base.env` 新增 `BATCH.JOB.MANAGED_BY`；`managedBy` 经 `base.string.normalize` 与 `trim` 后，非空时先校验总长度不超过 63，再用 `mustRegexMatch` 校验，最后以带引号字符串输出。
- rationale：draft 要求按官方定义处理字段正则；工程规则要求正则常量集中于 `base.env`；官方约束为首段 RFC 1123 子域、首个 `/` 后为非空 RFC 3986 HTTP 路径字符，总长不超过 63。
- pattern（`_env.tpl` 中的 YAML 双引号标量）：

```yaml
BATCH:
  JOB:
    MANAGED_BY: "^[a-z0-9]([-a-z0-9]{0,61}[a-z0-9])?(\\.[a-z0-9]([-a-z0-9]{0,61}[a-z0-9])?)*/(?:[-A-Za-z0-9._~!$&'()*+,;=:@/]|%[0-9A-Fa-f]{2})+$"
```

### Decision: template 委托

- requirements：`batch.jobSpec 子模板委托`
- choice：以原始 `.` 直接调用现有 `core.podTemplateSpec`；`fromYaml` 后排除解析错误，返回空 map 时按 `template` 必填中断，否则以 `base.field` 与 `base.map` 渲染。
- rationale：draft 要求 `template` 必填、向下透传 `.` 且复用现有实现；与 `apps.deploymentSpec` 委托 `core.podTemplateSpec` 的既有模式一致。

### Decision: selector、podFailurePolicy 与 successPolicy 委托

- requirements：`batch.jobSpec 子模板委托`
- choice：通过 `base.get` 读取字段并用 `fromYaml` 恢复为原生 map；`fromYaml` 错误（包括非 map 输入）时中断并指出字段，恢复结果必为 map；分别以该 map 为上下文调用现有 `definitions.labelSelector` 与占位 `definitions.podFailurePolicy`、`definitions.successPolicy`；子模板空输出时省略字段。
- rationale：draft 指定复用 `definitions.labelSelector`，并允许 `podFailurePolicy`、`successPolicy` 使用原生 map；`selector` 的抽象简写与原生 map 归一化由 `definitions.labelSelector` 负责。

### Decision: 不可用子模板占位

- requirements：`batch.jobSpec 子模板委托`
- choice：`definitions.podFailurePolicy`、`definitions.successPolicy` 不在本 change 创建；验证时在 `/tmp/sd-kube-chart/` 临时 Chart 为二者提供同名 fixture。`core.podTemplateSpec` 与 `definitions.labelSelector` 复用仓库现有实现；需要受控空输出或非法 YAML 时，使用仅加载本模板、`base.*` 与同名 fixture 的独立 Chart，不加载真实子模板。
- rationale：draft 要求 `include` 名称占位且不创建未列出的子模板，并明确 `template` 验证时假设 `core.podTemplateSpec` 返回结果正确。

## 依赖契约

### Dependency: `base.get`

- availability：`existing`
- source：`templates/base/_get.tpl`
- operation：`consume`
- input：`list [上下文, 字段路径]`。
- output：字段 YAML 字符串；字段缺失时为空输出。
- ownership：依赖层负责数据源优先级、别名解析与序列化；本层负责字段路径、YAML 恢复和业务校验。

### Dependency: `base.env`

- availability：`existing`
- source：`templates/base/_env.tpl`
- operation：`update`
- input：任意占位值。
- output：包含新增 `BATCH.JOB.MANAGED_BY` 的常量 Map。
- ownership：依赖层声明常量结构与类型；本层只新增该键与注释，不改动既有常量。

### Dependency: `base.field`

- availability：`existing`
- source：`templates/base/_field.tpl`
- operation：`consume`
- input：`list [键名, 值, 渲染模板, 允许值列表]`。
- output：单字段 YAML；空值不输出，不在允许值列表时中断。
- ownership：依赖层负责引号、格式与枚举校验；本层负责取值、归一化与字段生效判断。

### Dependency: `base.int`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：int、int64、无小数 float64 或整数字符串。
- output：十进制整数字符串；小数、非整数与其他类型中断。
- ownership：依赖层负责整数形态与 int64 范围；本层负责传入字段值与业务范围。

### Dependency: `base.int.range`

- availability：`existing`
- source：`templates/base/_validate.tpl`
- operation：`consume`
- input：`list [数值, 最小值, 最大值]`；最大值可省略。
- output：校验通过的数值；越界时中断。
- ownership：依赖层只执行区间校验；本层提供官方类型对应的区间。

### Dependency: `base.string.normalize`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`base.get` 输出的 YAML 标量文本。
- output：解码后的字符串；空输入返回空字符串；非字符串中断。
- ownership：依赖层负责 YAML 标量恢复；本层负责 trim 与后续业务校验。

### Dependency: `base.string.enum`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`list [字符串, 允许值列表]`。
- output：允许值列表中的官方拼写；未命中时中断。
- ownership：依赖层负责大小写不敏感归一化；本层提供官方枚举列表。

### Dependency: `base.isFromYamlError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`fromYaml` 返回值。
- output：`"true"` 或 `"false"`。
- ownership：依赖层只识别解析错误形态；本层负责错误消息与回退分支。

### Dependency: `base.bool`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：bool 或 `"true"`/`"false"` 字符串。
- output：布尔文本；其他类型或字面量中断。
- ownership：依赖层负责布尔形态校验；本层负责字段生效判断。

### Dependency: `base.map`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：map。
- output：YAML 字符串；非 map 中断。
- ownership：依赖层负责 map 类型门禁与序列化；本层负责空输出省略。

### Dependency: `core.podTemplateSpec`

- availability：`existing`
- source：`templates/api-resources/Core/_PodTemplateSpec.tpl`
- operation：`consume`
- input：当前上下文 `.`，包含 PodTemplateSpec 的扁平字段。
- output：PodTemplateSpec YAML 字段片段 map；无有效字段时为空输出；子模板自身失败时中断。
- ownership：依赖层负责 metadata、spec 渲染与 `_kind` 设置；本层只透传上下文、排除解析错误，并将空输出按 `template` 必填中断。

### Dependency: `definitions.labelSelector`

- availability：`existing`
- source：`templates/api-resources/Definitions/_LabelSelector.tpl`
- operation：`consume`
- input：`selector` 字段的原生 map，要求 `matchLabels`，可包含字符串简写或原生 map 的 `matchExpressions`。
- output：LabelSelector YAML 字段片段 map；必填缺失、非法输入或非法输出时中断。
- ownership：依赖层负责 `matchExpressions` 简写归一化与 `matchLabels` 校验渲染；本层负责 map 恢复、空值省略与渲染。

### Dependency: `definitions.podFailurePolicy`

- availability：`unavailable`
- source：无
- operation：`consume`
- input：`podFailurePolicy` 字段恢复后的原生 map。
- output：PodFailurePolicy YAML 字段片段 map；本 change 不提供实现。
- ownership：未来 change 负责实现；本 change 只负责 map 恢复、空值省略与渲染。

### Dependency: `definitions.successPolicy`

- availability：`unavailable`
- source：无
- operation：`consume`
- input：`successPolicy` 字段恢复后的原生 map。
- output：SuccessPolicy YAML 字段片段 map；本 change 不提供实现。
- ownership：未来 change 负责实现；本 change 只负责 map 恢复、空值省略与渲染。

## 代码边界

### `templates/api-resources/Batch/_JobSpec.tpl`

- access：`write`
- operations：`add` `define "batch.jobSpec"`、整体契约注释与各字段注释；委托 `core.podTemplateSpec`、`definitions.labelSelector`、`definitions.podFailurePolicy`、`definitions.successPolicy`。
- writable-scopes：新增的 `batch.jobSpec` define 块。

### `templates/base/_env.tpl`

- access：`write`
- operations：`add` `BATCH.JOB.MANAGED_BY` 常量与注释。
- writable-scopes：`BATCH:` 常量子树。

## 验证设计

- 真实集成最小有效：在 `/tmp/sd-kube-chart/` 新建最小 Chart，加载本 change 模板、`base.*`、`core.podTemplateSpec` 与 `definitions.labelSelector` 真实实现，以及 `definitions.podFailurePolicy`、`definitions.successPolicy` 同名 fixture；输入提供可渲染的最小 PodTemplateSpec 字段（`containers` 每项含 `name` 与 `image`）时，输出只含 `template`。
- 真实集成较完整有效：提供全部字段与合法值，验证字段顺序、枚举大小写归一化、显式 `0`、真实 `definitions.labelSelector` 的 selector 渲染，以及两个 policy fixture 的委托结果。
- 真实集成关键失败：非法枚举、负数/小数/超 int32 整数、`activeDeadlineSeconds: 0`、非法或超长 `managedBy`、非法布尔、三个结构字段非 map、policy fixture 返回非法 YAML 均中断。
- fixture 调用方边界：使用仅加载本模板、`base.*` 与四个同名 fixture 的独立 Chart；`core.podTemplateSpec` fixture 返回空输出时按缺少 `template` 中断，返回非法 YAML 时中断；`definitions.labelSelector`、`definitions.podFailurePolicy`、`definitions.successPolicy` fixture 返回空输出时对应字段省略，返回非法 YAML 时中断；结论只证明本模板的调用、错误保护与渲染分支，不证明真实结构实现。
- 验证在 `/tmp/sd-kube-chart/` 新建的最小 application Chart 中执行，不能表述为完整发布检查。
