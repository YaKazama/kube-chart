# scheduling.priorityClass 设计

## 技术目标

- capability：`scheduling.priorityClass`
- artifact-type：Helm library Chart 命名模板与 core 能力文档
- target：`templates/api-resources/Scheduling/_PriorityClass.tpl`（`scheduling.priorityClass`）、`templates/base/_types.tpl`（`base.signedInt`）、`templates/api-resources/Definitions/_ObjectMeta.tpl`（`definitions.objectMeta` 的 `PriorityClass` namespace 排除）、`openspec/rules/values-schema.md`（integer 字符串规则对齐）、`openspec/references/core-capabilities.md`（`base.signedInt` 契约记录）

## 设计决策

### Decision: 目标文件与命名模板归属

- requirements：`渲染 scheduling.k8s.io/v1 PriorityClass`、`base.signedInt 有符号整数归一化`
- choice：顶层资源模板写入新文件 `templates/api-resources/Scheduling/_PriorityClass.tpl`，定义 `scheduling.priorityClass`，与 Kubernetes API 组目录 `Scheduling` 及 `scheduling.k8s.io` 组命名空间一致；新增基础能力 `base.signedInt` 写入 `templates/base/_types.tpl`，紧邻 `base.int` 定义，保持同文件同类能力布局；`definitions.objectMeta` 在 `templates/api-resources/Definitions/_ObjectMeta.tpl` 原地更新。
- rationale：`openspec/rules/helm-templates.md` 要求资源文件与 Kind 对应、文件位于 `<APIGroup>` 目录、命名模板使用 `<小写 API 组>.<能力>`；`base` 公共能力只依赖自身，`base.signedInt` 与 `base.int` 同属基础类型能力；draft 已锁定模板名与文件目录。

### Decision: 顶层资源身份、固定头部与字段顺序

- requirements：`渲染 scheduling.k8s.io/v1 PriorityClass`
- choice：在 `define "scheduling.priorityClass"` 内先将 `_rkind`、`_kind` 原地设为 `PriorityClass` 并移除 `_pkind`，随后无条件输出字面量 `apiVersion: "scheduling.k8s.io/v1"` 与 `kind: "PriorityClass"`；其后按本地镜像官方字段表顺序输出 `description`、`globalDefault`、`metadata`、`preemptionPolicy`、`value`。`metadata` 以当前上下文委托 `definitions.objectMeta`，结果经 `fromYaml` 恢复并以 `base.isFromYamlError` 排除解析错误后，校验非空且含 `name`，再以 `base.field` + `base.map` 输出。不输出 `status`、`---` 或其他资源。
- rationale：工程规则要求顶层资源模板在 `define` 内最先渲染固定头部，源码与输出字段顺序与官方字段表一致；写入 `_rkind`、`_kind` 并移除 `_pkind` 是既有资源模板身份契约，可使 `definitions.objectMeta` 按 `PriorityClass` 身份省略 `namespace`；字段顺序取自 `openspec/references/kubernetes-api-v1.36.html` 的 PriorityClass 字段表。

### Decision: description、globalDefault 与 preemptionPolicy 处理

- requirements：`PriorityClass 可选字段渲染`
- choice：`description` 以 `base.get` 可取读取，经 `base.string.normalize` 解码并 `trim`，非空时以 `base.field` + `quote` 输出；`globalDefault` 以 `base.get` 可取读取并 `trim`，经 `base.scalar.bool` 解码与类型门禁，非空结果（含显式 `false` 的 `"false"` 文本）以 `base.field` + `base.bool` 输出；`preemptionPolicy` 以 `base.get` 可取读取，经 `base.string.normalize` 解码并 `trim`，非空时用 `base.string.enum` 大小写不敏感归一化为 `Never` 或 `PreemptLowerPriority`，再以 `base.field` + `base.string` + 官方允许值列表输出。三个字段缺失、`null` 或空字符串时均不输出，不补写 API 默认值。
- rationale：三字段均在本地镜像中标记为可选；复用既有可选字符串、布尔与枚举处理模式，与 `core.configMap.immutable`、`core.nodeSpec.podCIDR`、`core.podSpec.preemptionPolicy` 保持一致；`base.scalar.bool` 使 `"false"` 与原生 `false` 都输出 `false`，满足文档显式 `false` 输出要求；`base.string.enum` 与官方允许值列表共同完成归一化与大小写敏感终检。

### Decision: value 必填归一化与范围校验

- requirements：`PriorityClass value 校验与渲染`
- choice：`value` 以 `base.get` 的 `required=true` 与 `allowEmpty=false` 读取，经 `base.scalar` 按 YAML 标量语义解码并取 `.value`（空值已由 `base.get` 拒绝）；随后交新增 `base.signedInt` 归一化为十进制文本，再用 Sprig `int` 转数值并由 `base.int.range` 校验 `[-2147483648, 1000000000]` 闭区间，最后以 `base.field` + `base.int` 输出 integer。`base.int.range` 越界失败保留其自身前缀与区间信息。`value` 为数组或 map 时由 `base.scalar` 以非标量中断；`value` 为布尔值时 `base.scalar` 解码为 `true`/`false` 文本，再由 `base.signedInt` 以非整数字符串中断。
- rationale：本地镜像未将 `value` 标为 optional，且 Kubernetes 校验源码将其定义为必填 int32，故必填；draft 明确 `value` 必填、允许带符号纯数字字符串并复用 `base.signedInt`；`base.scalar` 负责剥离 `base.get` 输出的 YAML 引号与类型文本，`base.int.range` 已提供闭区间校验与允许范围错误信息，源码中多处 integer 字段沿用该调用模式。

### Decision: base.signedInt 契约与实现边界

- requirements：`base.signedInt 有符号整数归一化`
- choice：在 `templates/base/_types.tpl` 新增 `define "base.signedInt"` 及紧邻中文整体契约注释。`int`/`int64` 直接 `printf "%d"`；`float64` 要求无小数且在 int64 范围后 `printf "%.0f"`，否则以 `[base.signedInt]` 前缀中断；`string` 先 `trim`，非空且匹配 `base.env` 的 `TYPES.INT`（`^[+-]?\d+$`）才继续，否则中断。字符串解析时记录符号、剥离符号，并复用 `base.env` 的 `TYPES.ZERO` 捕获组折叠前导零，折叠为空后取 `"0"`；`-0` 与 `+0` 归一化为 `0`；按符号选择 int64 上界或下界绝对值 `9223372036854775807` / `9223372036854775808` 做长度与字典序比较，越界中断并给出 int64 闭区间；返回带符号十进制文本。其他类型中断。
- rationale：draft 已确认 `base.signedInt` 的输入、前导零折叠、int64 闭区间与十进制文本返回契约；复用既有 `TYPES.INT` 常量避免内联正则；使用字符串长度与字典序比较避免 `atoi` 溢出与八进制解释，与 `base.int` 既有实现策略一致；不修改 `base.int` 以保持无符号现状及已对齐的 values-schema 规则。

### Decision: definitions.objectMeta 的 PriorityClass namespace 排除

- requirements：`definitions.objectMeta 对 PriorityClass 的 namespace 处理`
- choice：在 `definitions.objectMeta` 的 namespace 排除条件 `has $effectiveKind (...)` 列表中新增 `"PriorityClass"`，并同步更新头部行为说明中 `namespace` 条目的排除范围描述；名称仍按默认 `name` 模式处理，不新增模式分支。
- rationale：PriorityClass 为 cluster-scoped；既有集群级资源（`Namespace`、`ClusterRole`、`ClusterRoleBinding`、`CertificateSigningRequest`、`ClusterTrustBundle`、`IPAddress`、`IngressClass`、`ServiceCIDR`）均以该列表排除 `namespace`，draft 已确认沿用此方式。

### Decision: integer 字符串规则对齐

- requirements：`integer 字符串规则对齐`
- choice：更新 `openspec/rules/values-schema.md` 的 integer 规则条目，使 `values.schema.yaml` 规则表述为：integer 字段接受整数与去除首尾空白后仅由十进制数字组成、可含前导零的字符串，不带正负号；带正负号的字符串仅由使用 `base.signedInt` 的有符号字段接受。同时在 `openspec/references/core-capabilities.md` 的 `## YAML 标量归一化` 增加 `base.signedInt` 条目描述其输入与返回边界。
- rationale：draft 已确认修正 `values-schema.md` 对齐 `base.int` 现状；`core-capabilities.md` 自述用于定义核心命名模板调用契约，新增公开 `base.*` 能力必须登记其入参与返回边界，避免无契约调用。

### Decision: 失败消息归属

- requirements：`渲染 scheduling.k8s.io/v1 PriorityClass`、`PriorityClass value 校验与渲染`
- choice：本模板主动产生的失败消息使用 `[scheduling.priorityClass] <字段>: <原因>` 前缀（metadata 解析错误、空输出、缺少 `name`）；委托 `definitions.objectMeta`、`base.get`、`base.scalar`、`base.scalar.bool`、`base.string.normalize`、`base.string.enum`、`base.signedInt`、`base.int.range`、`base.field` 时保留其自身前缀。`base.signedInt` 自身失败统一使用 `[base.signedInt]` 前缀。
- rationale：工程规则要求失败消息统一为 `[模板名] 字段路径: 错误原因`，被委托能力保留自身前缀，与既有资源模板模式一致。

## 依赖契约

### Dependency: `definitions.objectMeta`

- availability：existing
- source：`templates/api-resources/Definitions/_ObjectMeta.tpl`
- operation：update
- input：已设置 `_rkind`、`_kind` 为 `PriorityClass` 并移除 `_pkind` 的可写 map 上下文，含标准 metadata 字段。
- output：可嵌入 `metadata` 下的 YAML 字段片段；`PriorityClass` 身份下不输出 `namespace`；`name`/`fullname` 缺失时由 `base.name` 中断。
- ownership：名称、标签、注解、`namespace` 与身份模式由该模板收口；本层负责身份写入、`_pkind` 移除、解析错误保护、空输出与 `name` 存在性校验及 `metadata` 嵌入。

### Dependency: `base.signedInt`

- availability：existing
- source：`templates/base/_types.tpl`
- operation：add
- input：`int`、`int64`、无小数 `float64`，或去除首尾空白后匹配 `^[+-]?[0-9]+$` 的十进制整数字符串。
- output：十进制整数文本（`-0`/`+0` 归一化为 `0`，前导零折叠）；小数、越界、空串、非数字与其他类型以 `[base.signedInt]` 前缀中断。
- ownership：`base.signedInt` 负责有符号整数形态、符号与前导零归一、int64 闭区间与文本输出；字段范围由调用方或 `base.int.range` 负责。

### Dependency: `base.get`

- availability：existing
- source：`templates/base/_get.tpl`
- operation：consume
- input：`list [上下文, 字段路径, (dict 选项)]`；`value` 使用 `dict "required" true "allowEmpty" false`，`description`、`globalDefault`、`preemptionPolicy` 使用默认可选模式；默认别名识别。
- output：YAML 字符串；可选字段缺失、`null` 或空字符串时为空输出；`value` 缺失、`null`、空字符串或仅空白字符串时中断。
- ownership：多源取值、别名识别、必填与显式空字符串追踪由该模板负责；本层负责 YAML 标量解码与字段处理。

### Dependency: `base.scalar`

- availability：existing
- source：`templates/base/_scalar.tpl`
- operation：consume
- input：`base.get` 返回的标量文本字符串。
- output：含 `kind` 与 `value` 的 map；空输入返回 `kind: invalid` 与空 `value`；非法标量中断。
- ownership：YAML 标量解码与类型分类由该模板负责；本层仅取 `.value` 文本交给 `base.signedInt`。

### Dependency: `base.scalar.bool`

- availability：existing
- source：`templates/base/_scalar.tpl`
- operation：consume
- input：`base.get` 返回文本经 `trim` 的 string，或 `list [raw, insensitive]`。
- output：`"true"`、`"false"` 或空字符串；非法布尔形态由 `base.bool` 中断。
- ownership：YAML 标量解码与布尔归一由该模板负责；本层负责字段生效判断与输出。

### Dependency: `base.bool`

- availability：existing
- source：`templates/base/_types.tpl`
- operation：consume
- input：bool 或 `"true"`/`"false"` 字符串。
- output：布尔文本；其他输入中断。
- ownership：最终布尔类型门禁由该模板负责；本层只传入已归一化结果。

### Dependency: `base.string.normalize`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- input：`base.get` 返回的 YAML 标量文本。
- output：解码后的 string；空输入或 `null` 返回空字符串；非 string 标量中断。
- ownership：标量解码与引号剥离由该模板负责；`trim` 与字段生效由本层负责。

### Dependency: `base.string.enum`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- input：`list [已归一化并 trim 的值, 允许值列表]`；`preemptionPolicy` 使用 `list "Never" "PreemptLowerPriority"`。
- output：允许值列表中的官方拼写；未命中时中断并给出合法范围。
- ownership：大小写不敏感归一化由该模板负责；最终大小写敏感校验由 `base.field` 允许值列表完成。

### Dependency: `base.int.range`

- availability：existing
- source：`templates/base/_validate.tpl`
- operation：consume
- input：`list [num, min, max]`，三个数值均为 int/int64/float64；`value` 使用 `list (int <base.signedInt 返回文本>) -2147483648 1000000000`。
- output：校验通过的数值；越界或参数非法中断并给出区间。
- ownership：数值闭区间校验与范围错误信息由该模板负责；不转换类型、不定义字段语义。

### Dependency: `base.int`

- availability：existing
- source：`templates/base/_types.tpl`
- operation：consume
- input：`int`、`int64`、无小数 `float64` 或无符号十进制整数字符串。
- output：十进制整数文本；非法输入中断。
- ownership：作为 `base.field` 的 integer 渲染器完成最终类型门禁与输出；`value` 传入的是已通过 `base.int.range` 的原生整数，不使用其字符串分支。

### Dependency: `base.field`

- availability：existing
- source：`templates/base/_field.tpl`
- operation：consume
- input：`list [key, value, 渲染模板, (允许值列表)]`；使用 `quote`、`base.bool`、`base.string` + 允许值列表、`base.int`、`base.map`。
- output：单个 YAML 字段片段；渲染结果为空时不输出。
- ownership：缩进、引号、块标量与枚举终检由该模板负责；本层负责字段生效条件与顺序。

### Dependency: `base.map`

- availability：existing
- source：`templates/base/_types.tpl`
- operation：consume
- input：map。
- output：序列化 YAML 字符串；非 map 中断。
- ownership：`metadata` 的 YAML 输出与类型门禁由该模板负责。

### Dependency: `base.isFromYamlError`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- input：`fromYaml` 返回值。
- output：`"true"` 或 `"false"`。
- ownership：仅识别 Helm 解析错误形态；本层据此中断并给出 `metadata` 失败信息。

### Dependency: `base.env`

- availability：existing
- source：`templates/base/_env.tpl`
- operation：consume
- input：任意占位值 `""`。
- output：常量 Map，含 `TYPES.INT`（`^[+-]?\d+$`）与 `TYPES.ZERO`（`^([+-]?)0+(\d*)$`）。
- ownership：正则常量定义由该模板负责；`base.signedInt` 只读取 `TYPES.INT` 与 `TYPES.ZERO`，不新增常量。

## 代码边界

### `templates/api-resources/Scheduling/_PriorityClass.tpl`

- access：write
- operations：`add` `define "scheduling.priorityClass"`、紧邻 `define` 之前的中文整体契约注释与 `define` 内各字段中文注释；处理 `apiVersion`、`kind`、`description`、`globalDefault`、`metadata`、`preemptionPolicy`、`value`。
- writable-scopes：新增文件全部内容。

### `templates/base/_types.tpl`

- access：write
- operations：`add` `define "base.signedInt"` 及其紧邻中文整体契约注释。
- writable-scopes：紧邻 `base.int` 与 `base.int.positive` 之间新增的 `base.signedInt` 契约注释与 `define` 块。

### `templates/api-resources/Definitions/_ObjectMeta.tpl`

- access：write
- operations：`update` 整体契约注释中 `namespace` 条目的排除范围说明；`update` `namespace` 排除条件 `has $effectiveKind (...)` 列表，新增 `"PriorityClass"`。
- writable-scopes：头部行为说明的 `namespace` 条目，以及 `define "definitions.objectMeta"` 内 `namespace` 输出的 `has $effectiveKind` 排除条件。

### `openspec/rules/values-schema.md`

- access：write
- operations：`update` integer 字段字符串规则条目，使其对齐 `base.int` 无符号纯数字字符串现状，并注明带符号字符串仅由使用 `base.signedInt` 的有符号字段接受。
- writable-scopes：integer 字段字符串规则所在条目。

### `openspec/references/core-capabilities.md`

- access：write
- operations：`update` `## YAML 标量归一化` 节，在 `base.scalar.int` 之后增加 `base.signedInt` 能力条目，说明入参、归一化、int64 闭区间与返回文本边界。
- writable-scopes：`## YAML 标量归一化` 节新增的 `base.signedInt` 条目。

### `templates/base/_get.tpl`

- access：read
- operations：调用 `base.get` 读取五个字段。

### `templates/base/_field.tpl`

- access：read
- operations：调用 `base.field` 输出各字段。

### `templates/base/_convert.tpl`

- access：read
- operations：调用 `base.string.normalize`、`base.string.enum` 与 `base.isFromYamlError`。

### `templates/base/_scalar.tpl`

- access：read
- operations：调用 `base.scalar` 与 `base.scalar.bool`。

### `templates/base/_validate.tpl`

- access：read
- operations：调用 `base.int.range`。

### `templates/base/_env.tpl`

- access：read
- operations：`base.signedInt` 读取 `TYPES.INT` 与 `TYPES.ZERO` 常量。

## 验证设计

- 最小有效输入：仅 `name` 与 `value: 1000`，断言输出依次为 `apiVersion: "scheduling.k8s.io/v1"`、`kind: "PriorityClass"`、`metadata`、`value`，不含 `description`、`globalDefault`、`preemptionPolicy`、`status` 与 `---`。
- 较完整有效输入：`description` 含首尾空白、`globalDefault: false`、`preemptionPolicy: never`、`value: "-5"`、`labels`/`annotations`/`namespace`，断言官方字段顺序、`description` 去空白、`globalDefault` 输出 `false`、`preemptionPolicy` 归一化为 `Never`、`metadata` 不含 `namespace`。
- 关键失败输入：`name`/`fullname` 缺失；`globalDefault` 非法布尔文本；`preemptionPolicy` 非法枚举；`value` 缺失、`null`、空字符串、仅空白字符串、`-2147483649`、`1000000001`、`1.5`、`"1.5"`、`"abc"`、布尔、数组与 map，断言 `helm template` 失败并匹配对应前缀与范围信息。
- `base.signedInt` 独立场景：加载真实 `templates/base/_types.tpl` 与 `_env.tpl`，覆盖 `"0012"`、`"+3"`、`"-007"`、`"-0"`、`"+0"`、`" -42 "`、原生整数、无小数 `float64`、int64 边界字符串与数值；失败覆盖小数、越界字符串与数值、`""`、空白串、`"-"`、`"+"`、`"abc"`、bool、数组、map，断言 `[base.signedInt]` 前缀。
- `definitions.objectMeta` 场景：加载真实 `_ObjectMeta.tpl` 及其依赖，断言 `PriorityClass` 身份下输入 `namespace` 时输出不含 `namespace`，并回归其他资源身份的 `namespace` 输出不变。
- 真实依赖边界：验证 Chart 加载真实 `base.*` 与 `definitions.*`，不使用同名 fixture 替代被依赖模板。
- 文档项边界：`values-schema.md` 与 `core-capabilities.md` 不产生 `helm template` 场景，由实施时的静态检查与 `/opsx:ck:publish` 的文档一致性检查覆盖。
