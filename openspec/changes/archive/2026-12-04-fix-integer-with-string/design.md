# integer 字段接受纯数字字符串设计

## 技术目标

- capability：integer 与 Quantity 字段输入归一化
- artifact-type：Helm library Chart 命名模板与字段模板
- target：`templates/base/_types.tpl` 的 `base.int`、`templates/base/_scalar.tpl` 的 `base.scalar.int`、`templates/base/_get.tpl` 的 `empty` 参数、`templates/base/_env.tpl` 的整数与 Quantity 常量、`templates/base/_k8s.tpl` 的 Quantity 能力，以及 `templates/api-resources/` 下的 integer 与 Quantity 字段调用点

## 设计决策

### Decision: 集中式无符号十进制字符串归一化

- requirements：`integer 字段字符串输入`、`integer 字段范围与错误信息`
- choice：在 `base.int` 的 string 分支中先 `trim`，再以 `TYPES.POSITIVE_INT` 要求全部字符为十进制数字；剔除前导零后按字符串长度与字典序比较 int64 上界 `9223372036854775807`，通过后以 `atoi` 输出十进制文本；空字符串与非纯数字字符串中断。
- rationale：所有 integer 字段共用同一入口，避免 Sprig `int`/`atoi` 将 `"0644"` 按八进制解释或静默溢出；字符串形式只接受非负值，负值由原生数字分支保留。

### Decision: 标量包装保留来源数值类型

- requirements：`integer 字段字符串输入`
- choice：`base.scalar.int` 对 `base.scalar` 的 `kind=int` / `kind=int64` 使用 `atoi` 还原整数，对 `kind=float64` 使用 `float64` 还原数值，再交 `base.int`；仅 `kind=string` 使用 `allowQuoted` 策略决定交给 `base.int` 的解码文本。
- rationale：`base.scalar.value` 始终是文本，直接把 int/float64 的 `value` 传给 `base.int` 会把原生 `-1` 误判为带符号字符串；还原来源类型后，原生负值与整数浮点可由字段策略决定是否接受，字符串仍走统一无符号规则。

### Decision: 显式空值字段级启用

- requirements：`integer 字段字符串输入`、`显式空值判断范围`
- choice：`base.get` 新增可选 `empty` 参数，默认 `false`，位于强制类型之后；`empty=true` 时，叶子值为 string 且 `trim` 后为空记为显式空字符串，遍历结束仍无有效值时中断；`null`、缺失与空别名回退仍按未配置处理。仅 integer 字段在取值时传 `true`。
- rationale：空字符串失败需要与 `base.get` 的既有空值跳过语义区分；按字段启用可保持其他字段行为不变，并复用统一取值、别名与优先级逻辑。

### Decision: integer 字段调用点统一

- requirements：`integer 字段覆盖与特殊字段`
- choice：integer 字段统一经 `base.get` 的 `empty=true` 取值，再经 `base.scalar.int` 的 `list [raw, true]` 归一化；`definitions.probe.integer`、`definitions.sleepAction`、`old.serviceReference` 与端口字段在各自能力内完成同类归一化。文件模式字段继续使用 `base.fileMode`；`NodeSelectorRequirement` / `NodeSelectorTerm` 的 `Gt` / `Lt` 继续使用允许符号的 `TYPES.INT`。
- rationale：共享能力保证错误信息与范围一致；特殊字段保留自身语义，避免把文件模式八进制或 Gt/Lt 带符号整数误纳入无符号规则。

### Decision: 字段级负值策略

- requirements：`负值字段语义`
- choice：`tolerationSeconds` 先按 `base.scalar` 判断来源类型与符号；原生负整数归一化为 `0`，带符号字符串、负小数与其他非法形态中断。`fsGroup`、`runAsGroup`、`runAsUser` 在 `base.scalar.int` 归一化后交 `base.int.positive`，原生负值与带符号字符串中断。上述字段最终以可接受规范化整数文本的渲染器输出，避免再次经过只接受无符号字符串的 `base.int`。
- rationale：负值语义由字段决定，不能全局放行；`tolerationSeconds` 按官方语义将负值视为 0，安全上下文字段只接受非负值。

### Decision: Quantity 分派器

- requirements：`CPU Quantity 输入`、`内存 Quantity 输入`、`存储 Quantity 输入`、`扩展资源 Quantity 输入`、`Quantity 字段分类与归一化`
- choice：新增 `base.quantity` 作为公共入口，入参为 `list [value, category]`；category 为 `cpu`、`memory`、`storage` 或 `extended`，分别委托 `base.quantity.cpu`、`base.quantity.memory`、`base.quantity.storage`、`base.quantity.extended`。参数形态或类别非法时以 `[base.quantity]` 前缀中断。
- rationale：调用方只声明类别，不重复分派逻辑；子能力保持独立标量契约，仅由分派器或比较器调用，字段渲染通过 `base.quantity` + `base.rawString` 输出。

### Decision: CPU Quantity 收束

- requirements：`CPU Quantity 输入`、`Quantity 字段分类与归一化`
- choice：新增 `base.quantity.cpu`，对标量值接受非负原生整数、无小数 float64、纯数字字符串与 `<integer>m`；整数部分经 `base.int` 归一化并校验 int64 范围，`m` 后缀保留；其他形式以 `[base.quantity.cpu]` 前缀中断。`resources` 中的 `0` / `0m` 继续按未设置处理，其他字段的零值语义不变。
- rationale：CPU 只允许整数核值或整数毫核，避免小数核值、指数和单位歧义；子能力由分派器调用，并复用 `base.int` 的 trim、前导零与范围规则。

### Decision: 内存 Quantity 收束

- requirements：`内存 Quantity 输入`、`Quantity 字段分类与归一化`
- choice：新增 `base.quantity.memory`，对标量值只接受字符串 `<integer><unit>`，单位为 Ki…Ei 与 k/M/G/T/P/E；整数部分经 `base.int` 归一化，单位原样保留；原生 `0` / `0.0` 与字符串 `"0"` / `"00"` 作为零值例外返回 `0`；其他形式以 `[base.quantity.memory]` 前缀中断。
- rationale：内存值必须是带单位的整数，拒绝小数、指数和毫单位；子能力由分派器调用；零值例外保持既有字段零值语义。

### Decision: 存储 Quantity 收束

- requirements：`存储 Quantity 输入`、`Quantity 字段分类与归一化`
- choice：新增 `base.quantity.storage`，接受与内存类相同的 `<integer><unit>` 格式与单位集合；内部复用 `base.quantity.memory` 的解析、前导零与零值例外，但公共类别为 storage，调用方不得隐式使用 memory。
- rationale：存储与内存的输入格式相同但语义不同；独立类别使字段分类显式，同时避免复制格式解析逻辑；字段渲染通过 `base.quantity` + `base.rawString`。

### Decision: 扩展资源纯整数

- requirements：`扩展资源 Quantity 输入`
- choice：新增 `base.quantity.extended`，委托 `base.int.positive` 校验并输出非负整数，不使用 Quantity 单位解析；`resources` 中的扩展资源 `0` 继续按未设置处理。
- rationale：扩展资源通常是计数型资源，单位与小数无意义；独立能力保持与 CPU / 内存相同的分派结构，并复用既有正整数能力。

### Decision: Quantity 分类调用与比较

- requirements：`Quantity 字段分类与归一化`
- choice：`definitions.resourceRequirements` 的 cpu 分支使用 `base.quantity` 的 `cpu` 类别，memory 使用 `memory` 类别，ephemeral-storage 使用 `storage` 类别，`hugepages-<size>` 的 size 与值使用 `memory` 类别，扩展资源使用 `extended` 类别；`definitions.resourceFieldSelector.divisor` 按 `.cpu`、内存或临时存储资源选择对应类别；`definitions.emptyDirVolumeSource.sizeLimit` 与 `definitions.volume` 的 emptyDir sizeLimit 使用 `memory` 类别；`definitions.volumeResourceRequirements` 逐值用 `storage` 类别归一化并重建 map，`base.quantity.ge` 比较存储类 Quantity。
- rationale：公共入口统一分派，字段身份决定类别；子能力保持标量渲染器形态；逐值归一化保证前导零被剔除。

### Decision: 验证矩阵

- requirements：全部 Requirement
- choice：在 `/tmp/sd-kube-chart/` 新建最小 application Chart，依赖当前 library Chart，分别验证纯数字字符串、前导零、首尾空白、原生负值、带符号字符串、显式空值、int64 与字段范围、文件模式、Gt/Lt、CPU / 内存 / 存储 / 扩展资源 Quantity、零值、divisor、emptyDir sizeLimit 与 volumeResourceRequirements；对合法与失败场景分别断言输出或错误信息。
- rationale：本次改动覆盖共享能力与多处字段调用点，按能力与字段类别建立矩阵可同时约束共享入口和字段边界。

## 依赖契约

### Dependency: `base.int`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`update`
- input：int、int64、无小数 float64，或无符号十进制整数字符串
- output：十进制整数字符串；非法输入中断
- ownership：负责 trim、无符号十进制形态、前导零折叠与 int64 范围；字段范围由调用方或 `base.int.range` 负责

### Dependency: `base.scalar.int`

- availability：`existing`
- source：`templates/base/_scalar.tpl`
- operation：`update`
- input：raw string，或 `list [raw, allowQuoted]`；`allowQuoted` 缺省 `true`
- output：十进制整数字符串或空字符串；非法输入中断
- ownership：负责 YAML 标量解码与带引号策略，并保留 int/int64/float64 的来源数值语义；整数规则委托 `base.int`

### Dependency: `base.get`

- availability：`existing`
- source：`templates/base/_get.tpl`
- operation：`update`
- input：`list [上下文, 点分路径, 强制类型, empty, 必填校验, 别名, 合并模式, 调试]`
- output：YAML 字符串；`empty=true` 且仅命中显式空字符串时中断
- ownership：负责取值、优先级、合并与显式空字符串追踪；不定义字段默认值

### Dependency: `base.env`

- availability：`existing`
- source：`templates/base/_env.tpl`
- operation：`update`
- input：任意占位值
- output：常量 YAML map；包含 `TYPES.POSITIVE_INT`、`K8S.QUANTITY_CPU`、`K8S.QUANTITY_MEMORY` 与 `K8S.RESOURCE.HUGE_PAGES_PAIR`
- ownership：只声明静态常量；不再提供官方通用 `K8S.QUANTITY`、`K8S.RESOURCE.CPU`、`K8S.RESOURCE.HUGE_PAGES_QUANTITY`、`K8S.DIVISOR_CPU`、`K8S.DIVISOR_SIZE`

### Dependency: `base.int.range`

- availability：`existing`
- source：`templates/base/_validate.tpl`
- operation：`consume`
- input：`list [num]`、`list [num, min]` 或 `list [num, min, max]`
- output：范围内的数值；越界中断
- ownership：只做数值区间校验

### Dependency: `base.quantity`

- availability：`existing`
- source：`templates/base/_k8s.tpl`
- operation：`update`
- input：`list [value, category]`；category 为 `cpu`、`memory`、`storage` 或 `extended`
- output：子能力归一化结果；参数或类别非法时中断
- ownership：只做类别分派；CPU、内存、存储与扩展资源的格式和范围由子能力负责

### Dependency: `base.quantity.ge`

- availability：`existing`
- source：`templates/base/_k8s.tpl`
- operation：`update`
- input：`list [left, right]`，两个存储类 Quantity 值
- output：`"true"` 或 `"false"`；非法输入中断
- ownership：只比较存储类 Quantity 的数值大小，支持裸 `0` 与 binarySI/decimalSI 单位

### Dependency: `base.int.positive`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：非负 int、int64、无小数 float64 或无符号十进制整数字符串
- output：非负 int；负值、带符号字符串与非整数中断
- ownership：只做非负整数校验；扩展资源值由 `base.quantity.extended` 委托本能力归一化

### Dependency: `base.port`

- availability：`existing`
- source：`templates/base/_validate.tpl`
- operation：`consume`
- input：整数、无小数 float64 或无符号十进制整数字符串
- output：1-65535 的整数；非法输入中断
- ownership：只做端口形态与范围校验

### Dependency: `base.fileMode`

- availability：`existing`
- source：`templates/base/_validate.tpl`
- operation：`consume`
- input：整数、无小数 float64，或八进制/十进制文件模式字符串
- output：十进制 int；非法输入中断
- ownership：只做文件模式解析与 0-511 范围校验

### Dependency: `base.weightField`

- availability：`existing`
- source：`templates/base/_k8s.tpl`
- operation：`consume`
- input：上下文 map，或 `list [context, allowQuoted]`
- output：1-100 的整数值；非法输入中断
- ownership：负责必填取值与范围校验，整数归一化委托 `base.scalar.int`

### Dependency: `definitions.probe.integer`

- availability：`existing`
- source：`templates/api-resources/Definitions/_Probe.tpl`
- operation：`consume`
- input：上下文 map 与字段名
- output：单个 integer 字段 YAML；非法输入中断
- ownership：负责 Probe 阈值字段的取值、空值与整数归一化

### Dependency: `definitions.sleepAction`

- availability：`existing`
- source：`templates/api-resources/Definitions/_SleepAction.tpl`
- operation：`consume`
- input：上下文 map
- output：`seconds` 字段 YAML；非法输入中断
- ownership：负责 sleep 秒数取值、空值与范围校验

### Dependency: `old.serviceReference`

- availability：`existing`
- source：`templates/api-resources/Old/_ServiceReference.tpl`
- operation：`consume`
- input：上下文 map
- output：ServiceReference 字段 YAML；非法输入中断
- ownership：负责 `port` 的取值、空值与端口校验

## 代码边界

### `openspec/references/core-capabilities.md`

- access：`write`
- operations：`update` YAML 标量归一化中的 Quantity 条目，改为 `base.quantity` 分派器、CPU / 内存 / 存储 / 扩展资源子能力与 `base.quantity.ge` 存储比较
- writable-scopes：`## YAML 标量归一化` 中 Quantity 相关条目

### `templates/base/_env.tpl`

- access：`write`
- operations：`update` `TYPES.POSITIVE_INT`；`add` `K8S.QUANTITY_CPU`、`K8S.QUANTITY_MEMORY`；`remove` `K8S.QUANTITY`、`K8S.RESOURCE.CPU`、`K8S.RESOURCE.HUGE_PAGES_QUANTITY`、`K8S.DIVISOR_CPU`、`K8S.DIVISOR_SIZE`；保留 `K8S.RESOURCE.HUGE_PAGES_PAIR`
- writable-scopes：上述常量及其注释

### `templates/base/_types.tpl`

- access：`write`
- operations：`update` `base.int` 的 string 分支与契约注释
- writable-scopes：`base.int` 定义体及对应注释

### `templates/base/_scalar.tpl`

- access：`write`
- operations：`update` `base.scalar.int` 的 int/int64/float64/string 分支与契约注释
- writable-scopes：`base.scalar.int` 定义体及对应注释

### `templates/base/_get.tpl`

- access：`write`
- operations：`update` `base.get` 的 `empty` 参数解析、显式空字符串追踪与 Step 7 校验，并同步契约注释
- writable-scopes：`base.get` 参数解析、6.2 空值追踪、Step 7 与对应注释

### `templates/base/_k8s.tpl`

- access：`write`
- operations：`add` `base.quantity` 分派器、`base.quantity.cpu`、`base.quantity.memory`、`base.quantity.storage`、`base.quantity.extended`；`update` `base.quantity.ge` 为存储类 Quantity 比较器，以及 `base.weightField` 的带引号策略
- writable-scopes：`base.quantity`、`base.quantity.cpu`、`base.quantity.memory`、`base.quantity.storage`、`base.quantity.extended`、`base.quantity.ge`、`base.weightField` 定义体及对应注释

### `templates/api-resources/Apiregistration/_APIServiceSpec.tpl`

- access：`write`
- operations：`update` `groupPriorityMinimum`、`versionPriority` 的取值、空值与整数归一化
- writable-scopes：上述字段块及对应注释

### `templates/api-resources/Apps/_DaemonSetSpec.tpl`

- access：`write`
- operations：`update` `minReadySeconds`、`revisionHistoryLimit` 的取值、空值与整数归一化
- writable-scopes：上述字段块及对应注释

### `templates/api-resources/Apps/_DeploymentSpec.tpl`

- access：`write`
- operations：`update` `minReadySeconds`、`progressDeadlineSeconds`、`replicas`、`revisionHistoryLimit` 的取值、空值与整数归一化
- writable-scopes：上述字段块及对应注释

### `templates/api-resources/Apps/_ReplicaSetSpec.tpl`

- access：`write`
- operations：`update` `minReadySeconds`、`replicas` 的取值、空值与整数归一化
- writable-scopes：上述字段块及对应注释

### `templates/api-resources/Apps/_StatefulSetSpec.tpl`

- access：`write`
- operations：`update` `minReadySeconds`、`replicas`、`revisionHistoryLimit`、`ordinals.start` 的取值、空值与整数归一化
- writable-scopes：上述字段块及对应注释

### `templates/api-resources/Batch/_CronJobSpec.tpl`

- access：`write`
- operations：`update` `failedJobsHistoryLimit`、`startingDeadlineSeconds`、`successfulJobsHistoryLimit` 的取值、空值与整数归一化
- writable-scopes：上述字段块及对应注释

### `templates/api-resources/Batch/_JobSpec.tpl`

- access：`write`
- operations：`update` `activeDeadlineSeconds`、`backoffLimit`、`backoffLimitPerIndex`、`completions`、`maxFailedIndexes`、`parallelism`、`ttlSecondsAfterFinished` 的取值、空值与整数归一化
- writable-scopes：上述字段块及对应注释

### `templates/api-resources/Core/_PodSpec.tpl`

- access：`write`
- operations：`update` `activeDeadlineSeconds`、`terminationGracePeriodSeconds` 的取值、空值与整数归一化
- writable-scopes：上述字段块及对应注释

### `templates/api-resources/Definitions/_ConfigMapVolumeSource.tpl`

- access：`write`
- operations：`update` `defaultMode` 的显式空字符串判断与文件模式归一化
- writable-scopes：`defaultMode` 字段块及对应注释

### `templates/api-resources/Definitions/_ContainerPort.tpl`

- access：`write`
- operations：`update` `containerPort`、`hostPort` 的取值、空值与端口归一化
- writable-scopes：上述字段块及对应注释

### `templates/api-resources/Definitions/_DownwardAPIVolumeFile.tpl`

- access：`write`
- operations：`update` `mode` 的显式空字符串判断与文件模式归一化
- writable-scopes：`mode` 字段块及对应注释

### `templates/api-resources/Definitions/_DownwardAPIVolumeSource.tpl`

- access：`write`
- operations：`update` `defaultMode` 的显式空字符串判断与文件模式归一化
- writable-scopes：`defaultMode` 字段块及对应注释

### `templates/api-resources/Definitions/_EmptyDirVolumeSource.tpl`

- access：`write`
- operations：`update` `sizeLimit` 使用 `base.quantity.memory` 校验并归一化后输出
- writable-scopes：文件级契约注释、`sizeLimit` 字段块及对应注释

### `templates/api-resources/Definitions/_FCVolumeSource.tpl`

- access：`write`
- operations：`update` `lun` 的取值、空值与非负整数归一化
- writable-scopes：`lun` 字段块及对应注释

### `templates/api-resources/Definitions/_ISCSIVolumeSource.tpl`

- access：`write`
- operations：`update` `lun` 的取值、空值与非负整数归一化
- writable-scopes：`lun` 字段块及对应注释

### `templates/api-resources/Definitions/_KeyToPath.tpl`

- access：`write`
- operations：`update` `mode` 的显式空字符串判断与文件模式归一化
- writable-scopes：`mode` 字段块及对应注释

### `templates/api-resources/Definitions/_PodCertificateProjection.tpl`

- access：`write`
- operations：`update` `maxExpirationSeconds` 的取值、空值与范围归一化
- writable-scopes：`maxExpirationSeconds` 字段块及对应注释

### `templates/api-resources/Definitions/_PodSecurityContext.tpl`

- access：`write`
- operations：`update` `fsGroup`、`runAsGroup`、`runAsUser` 的取值、空值与整数归一化，并通过 `base.int.positive` 拒绝原生负值
- writable-scopes：上述字段块及对应注释

### `templates/api-resources/Definitions/_PreferredSchedulingTerm.tpl`

- access：`write`
- operations：`update` `weight` 的带引号整数字符串策略
- writable-scopes：`weight` 字段块及对应注释

### `templates/api-resources/Definitions/_Probe.tpl`

- access：`write`
- operations：`update` `definitions.probe.integer` 的整数归一化与字段调用点
- writable-scopes：`definitions.probe.integer` 定义体、六个整数字段调用点及对应注释

### `templates/api-resources/Definitions/_ProjectedVolumeSource.tpl`

- access：`write`
- operations：`update` `defaultMode` 的显式空字符串判断与文件模式归一化
- writable-scopes：`defaultMode` 字段块及对应注释

### `templates/api-resources/Definitions/_ResourceFieldSelector.tpl`

- access：`write`
- operations：`update` `divisor` 按 `.cpu`、内存或临时存储资源选择 `base.quantity` 的对应类别，归一化后以 `base.rawString` 输出；删除本地毫核换算与 DIVISOR 正则分支
- writable-scopes：文件级契约注释与示例、`divisor` 字段块及对应注释

### `templates/api-resources/Definitions/_ResourceRequirements.tpl`

- access：`write`
- operations：`update` cpu 分支使用 `base.quantity` 的 `cpu` 类别，hugepages 的 size 与值使用 `memory` 类别，memory 使用 `memory` 类别，ephemeral-storage 使用 `storage` 类别，扩展资源使用 `extended` 类别
- writable-scopes：文件级契约注释与示例、`definitions.resourceRequirements.field` 中上述分支及对应注释

### `templates/api-resources/Definitions/_RollingUpdateStatefulSetStrategy.tpl`

- access：`write`
- operations：`update` `partition` 的取值、空值与范围归一化
- writable-scopes：`partition` 字段块及对应注释

### `templates/api-resources/Definitions/_SecretVolumeSource.tpl`

- access：`write`
- operations：`update` `defaultMode` 的显式空字符串判断与文件模式归一化
- writable-scopes：`defaultMode` 字段块及对应注释

### `templates/api-resources/Definitions/_SecurityContext.tpl`

- access：`write`
- operations：`update` `runAsGroup`、`runAsUser` 的取值、空值与整数归一化，并通过 `base.int.positive` 拒绝原生负值
- writable-scopes：上述字段块及对应注释

### `templates/api-resources/Definitions/_ServiceAccountTokenProjection.tpl`

- access：`write`
- operations：`update` `expirationSeconds` 的取值、空值与范围归一化
- writable-scopes：`expirationSeconds` 字段块及对应注释

### `templates/api-resources/Definitions/_SleepAction.tpl`

- access：`write`
- operations：`update` `seconds` 的取值、空值、整数与范围归一化
- writable-scopes：`seconds` 字段块及对应注释

### `templates/api-resources/Definitions/_StatefulSetOrdinals.tpl`

- access：`write`
- operations：`update` `start` 的取值、空值与范围归一化
- writable-scopes：`start` 字段块及对应注释

### `templates/api-resources/Definitions/_Toleration.tpl`

- access：`write`
- operations：`update` `tolerationSeconds` 的取值、空值与整数归一化；原生负整数归一化为 `0`
- writable-scopes：`tolerationSeconds` 字段块及对应注释

### `templates/api-resources/Definitions/_TopologySpreadConstraint.tpl`

- access：`write`
- operations：`update` `maxSkew`、`minDomains` 的取值、空值与范围归一化
- writable-scopes：上述字段块及对应注释

### `templates/api-resources/Definitions/_Volume.tpl`

- access：`write`
- operations：`update` emptyDir 的 `sizeLimit` 使用 `base.quantity` 的 `memory` 类别
- writable-scopes：文件级契约注释与示例、emptyDir 分支中的 `sizeLimit` 解析与赋值及对应注释

### `templates/api-resources/Definitions/_VolumeResourceRequirements.tpl`

- access：`write`
- operations：`update` `limits` / `requests` 逐值使用 `base.quantity` 的 `storage` 类别归一化并重建 map，`base.quantity.ge` 比较存储类 Quantity
- writable-scopes：文件级契约注释与示例、`limits`、`requests` 字段块、共同资源键比较及对应注释

### `templates/api-resources/Definitions/_WeightedPodAffinityTerm.tpl`

- access：`write`
- operations：`update` `weight` 的取值、带引号整数字符串策略与范围归一化
- writable-scopes：`weight` 字段块及 `definitions.weightedPodAffinityTerm.normalize` 的注释

### `templates/api-resources/Old/_ServiceReference.tpl`

- access：`write`
- operations：`update` `port` 的取值、空值与端口归一化
- writable-scopes：`port` 字段块及对应注释

## 验证设计

- 在 `/tmp/sd-kube-chart/` 新建最小 application Chart，依赖当前 library Chart，以 `Context` 注入字段并执行 `helm template`。
- integer 矩阵：纯数字字符串、前导零、首尾空白、原生 `0`、原生正负整数、整数浮点、带符号字符串、小数文本、空字符串、仅空白字符串、int64 越界与字段越界。
- 特殊字段矩阵：`tolerationSeconds` 的原生负值归一化为 `0`，`fsGroup` / `runAsGroup` / `runAsUser` 的原生负值中断，`NodeSelectorRequirement` / `NodeSelectorTerm` 的 `Gt` / `Lt` 带符号值、`defaultMode` / `mode` 的 `"0644"`。
- Quantity CPU 矩阵：原生 `1`、`"1"`、`"500m"`、`"0500m"`；失败用例 `0.5`、`"0.5"`、`"1Gi"`、`"1e3"`、`"-1"`、`"1M"` 与 int64 越界。
- Quantity 存储矩阵：`"1Gi"`、`"512Mi"`、`"1G"`、`"01Gi"`、`"0"`、`"0Gi"`；失败用例 `1`、`"1"`、`"1.5Gi"`、`"1e3"`、`"1m"`、`"1gi"`、`"1GiB"` 与 int64 越界。
- Quantity 内存矩阵：`"1Gi"`、`"512Mi"`、`"1G"`、`"01Gi"`、`"0"`、`"0Gi"`；失败用例 `1`、`"1"`、`"1.5Gi"`、`"1e3"`、`"1m"`、`"1gi"`、`"1GiB"` 与 int64 越界。
- 扩展资源矩阵：`1`、`"01"`；失败用例 `"1Gi"`、`"1m"`、`0.5`、`"1e3"`、`"-1"`。
- Quantity 字段矩阵：`resourceFieldRef.divisor` 的 CPU、内存与存储类别、`emptyDir.sizeLimit`、`volumeResourceRequirements` 的逐值归一化与 requests 不超过 limits。
- 静态检查：对去除 `.git` 的 Chart 副本执行 `helm lint`，并对所有被修改模板执行实际渲染。
