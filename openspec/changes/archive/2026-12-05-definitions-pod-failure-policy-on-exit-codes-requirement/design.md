# definitions.podFailurePolicyOnExitCodesRequirement 设计

## 技术目标

- capability：`definitions.podFailurePolicyOnExitCodesRequirement`
- artifact-type：Kubernetes 结构命名模板
- target：`templates/api-resources/Definitions/_PodFailurePolicyOnExitCodesRequirement.tpl`

- capability：`base.slice.ascending`
- artifact-type：基础集合校验能力
- target：`templates/base/_collection.tpl` 中的 `define "base.slice.ascending"`

- capability：`base.slice.excludes`
- artifact-type：基础集合校验能力
- target：`templates/base/_collection.tpl` 中的 `define "base.slice.excludes"`

## 设计决策

### Decision: 单文件按官方顺序串行输出

- requirements：`definitions.podFailurePolicyOnExitCodesRequirement 字段渲染`
- choice：全部逻辑写入单个 `define`；按 `containerName` → `operator` → `values` 顺序"先算后输出"，每个字段校验通过后立即以 `base.field` 输出，不累积片段变量。
- rationale：`values` 的零值规则依赖已归一化的 `operator`，官方顺序中 `operator` 位于 `values` 之前，因此串行处理天然满足顺序约束，无需排序或片段拼接。

### Decision: containerName 复用容器名规则

- requirements：`containerName 渲染`
- choice：以 `include "base.get" (list . "containerName")` 取可选值，经 `base.string.normalize` 解码并 `trim`；结果为空时不输出；非空时交给 `base.rfc (list $containerName "1123")` 校验，再以 `base.field` 的 `quote` 输出。
- rationale：`containers[].name` 的既有实现是 `base.rfc` 的 `1123` 模式（RFC1123 label，63 字符上限），完全覆盖 draft 要求的"参照 `containers[].name`"。empty 与缺失按同一路径省略，符合 spec 的"缺失、null、空字符串或只含空白不输出且不失败"。

### Decision: operator 三段归一

- requirements：`operator 枚举渲染`
- choice：`base.get` 必填取值 → `base.string.normalize` 解码 → `trim` → 空值以本层前缀中断 → `base.string.enum (list $operator $allows)` 归一 → `base.field` 的允许值列表做大小写敏感终检。
- rationale：与本域 `containerRestartRuleOnExitCodes` 的 `operator` 处理完全同构，保证同域一致性；`base.string.enum` 提供大小写不敏感归一与合法值列举。

### Decision: values 归一化复用 base.int.positive

- requirements：`values 元素类型与归一化`
- choice：`base.get` 必填取值 → `fromYamlArray` → `base.isFromYamlArrayError` 排除解析错误 → `base.int.range (list <len> 1 255)` 校验数量 → `range` 逐项 `base.int.positive` 后 `int` 转换收集 → `base.field` 的 `base.slice` 输出。
- rationale：`base.int.positive` 已实测拒绝小数、负数、带符号写法、空字符串与非数字文本，接受整数值 `float64` 与纯十进制字符串并去除前导零；draft 明确该层由公共模板负责，本层不重复实现类型判定。数量上下限用 `base.int.range` 一次表达，与本域 `containerRestartRuleOnExitCodes` 的 `values` 写法一致。

### Decision: 零值约束按归一化 operator 判定

- requirements：`values 零值约束依赖 operator`
- choice：仅在归一化后 `operator` 为 `In` 时调用新增的 `base.slice.excludes (list $values (list 0))`；`NotIn` 直接跳过该检查。
- rationale：spec 要求使用归一化后的 operator，因此判定点必须在 `base.string.enum` 之后；`in`、`IN` 等写法已归一为 `In`，规则自然生效。把"禁止某些值"下沉为公共能力，避免在结构模板内写一次性的 `has` 判断。

### Decision: 严格递增下沉为公共能力

- requirements：`values 严格递增`
- choice：归一化收集完成后调用新增的 `base.slice.ascending (list <数值列表> true)`，以严格模式校验相邻元素后者大于前者。
- rationale：`mustUniq` 只能去重、不能报错；`sortAlpha` 只能排序、不能断言。严格递增一次覆盖 spec 的"有序"与"不重复"两条，且归一化后比较能让 `[1, "1"]` 判为重复。该能力对任何按 patch merge key 排序的数组字段都可复用。

### Decision: 新能力置于 base 集合层

- requirements：`values 零值约束依赖 operator`、`values 严格递增`；工程规则 `分层与依赖`
- choice：`base.slice.ascending` 与 `base.slice.excludes` 都定义在 `templates/base/_collection.tpl`，与该文件既有的 `base.slice.allows`、`base.slice.ips` 同层同风格：入参校验 → `range` 处理 → `toYamlPretty` 或原值返回。
- rationale：两项能力只依赖 Sprig 内置与 `base.env` 常量，无业务语义，符合 base 层"无状态原子能力"定位；放在 `_collection.tpl` 与既有 slice 能力同文件，避免新建文件。

### Decision: 失败消息前缀按归属划分

- requirements：`输出范围与失败消息归属`
- choice：只在字段路径判定、`operator` 空值判定与 `values` 数组解析失败三处由本模板 `fail`，使用 `[definitions.podFailurePolicyOnExitCodesRequirement]` 前缀并携带字段路径；其余校验一律 `include` 公共模板，其失败前缀与消息不被包装或改写。
- rationale：spec 要求本层失败带自身前缀、委托失败保留公共前缀。本层只对「字段类型形态」负责，取值、整数类型、数量区间、顺序与禁止值由公共模板负责，因此前缀归属与职责归属一致，不会出现同一规则在两处重复报错。

## 依赖契约

### Dependency: `base.get`

- availability：`existing`
- source：`templates/base/_get.tpl`
- operation：`consume`
- input：`list <上下文> "containerName"`；`list <上下文> "operator" (dict "required" true)`；`list <上下文> "values" (dict "required" true)`。
- output：YAML 字符串；必填路径缺失或为空时中断，可选路径未命中时为空输出。
- ownership：依赖层负责数据源优先级、`<叶子>Alias` 识别、必填校验与序列化；本层负责解码、空值判定与结构校验。

### Dependency: `base.string.normalize`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`base.get` 返回的 `containerName`、`operator` 原始文本。
- output：解码后的 string；空输入返回空字符串，非 string 标量或非法 YAML 标量时中断。
- ownership：只负责标量解码；本层负责 `trim` 与后续判定。

### Dependency: `base.rfc`

- availability：`existing`
- source：`templates/base/_k8s.tpl`
- operation：`consume`
- input：`list <已 trim 的 containerName> "1123"`。
- output：校验通过的原字符串；不符合 RFC1123 label 或超过 63 字符时中断。
- ownership：只负责语法与长度校验；本层负责何时调用与输出形态。

### Dependency: `base.string.enum`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`list <已 trim 的 operator> (list "In" "NotIn")`。
- output：允许值列表中的官方拼写；未命中时中断并给出允许值列表。
- ownership：只负责大小写不敏感归一；本层负责 `trim` 与终检参数。

### Dependency: `base.field`

- availability：`existing`
- source：`templates/base/_field.tpl`
- operation：`consume`
- input：`list "containerName" <已校验名> "quote"`；`list "operator" <归一化 operator> "quote" (list "In" "NotIn")`；`list "values" <正整数列表> "base.slice"`。
- output：带缩进的单字段 YAML；渲染模板类型非法或枚举未命中时中断。
- ownership：只负责字段序列化与枚举终检；本层负责字段生效条件与错误上下文。

### Dependency: `base.int.positive`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：`values` 数组的单个元素。
- output：非负整数的十进制字符串；小数、负数、带符号写法、空字符串、非数字文本与其他类型时中断。
- ownership：依赖层负责类型判定、范围校验与前导零归一；本层负责逐项调用、`int` 转换与列表收集。

### Dependency: `base.int.range`

- availability：`existing`
- source：`templates/base/_validate.tpl`
- operation：`consume`
- input：`list <values 元素个数> 1 255`。
- output：校验通过的数值；闭区间外中断并给出区间。
- ownership：只负责数值区间校验；本层负责传入元素个数与失败上下文。

### Dependency: `base.isFromYamlArrayError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`fromYamlArray` 对 `values` 原始文本的返回值。
- output：字符串布尔，仅数组解析错误返回 `"true"`。
- ownership：只识别 Helm 的数组解析错误形态；本层负责失败消息与后续分支。

### Dependency: `base.slice`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：已归一化并通过校验的正整数列表。
- output：列表 YAML 文本；非 slice 输入中断。
- ownership：提供最终类型门禁与整数归一化；本层负责元素收集与顺序保持。

### Dependency: `base.slice.ascending`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`list <数值 slice> <是否严格递增 bool>`。
- output：校验通过的同一列表 YAML 文本；非 slice、元素非 int/int64/整值 float64 或顺序不满足要求时中断；比较前统一转 `int64`，因此混合类型仍可比。
- ownership：本 change 在 `templates/base/_collection.tpl` 新增；本层只负责传入已归一化列表与严格模式。

### Dependency: `base.slice.excludes`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`list <slice> <禁止值 slice>`。
- output：校验通过的同一列表 YAML 文本；禁止值按字符串比较命中任一元素时中断。
- ownership：本 change 在 `templates/base/_collection.tpl` 新增；本层只负责传入归一化列表与禁止值 `(list 0)`。

## 代码边界

### `templates/api-resources/Definitions/_PodFailurePolicyOnExitCodesRequirement.tpl`

- access：`write`
- operations：`add` 文件本身、整体契约注释与 `define "definitions.podFailurePolicyOnExitCodesRequirement"`。
- writable-scopes：新建文件的全部内容。

### `templates/base/_collection.tpl`

- access：`write`
- operations：`add` `define "base.slice.ascending"` 与 `define "base.slice.excludes"` 及各自主契约注释。
- writable-scopes：上述两个新增 `define` 块及紧随其前的注释；文件其余已有序号、既有能力与其注释保持不变。

### `templates/base/_get.tpl`

- access：`read`
- operations：`consume` `base.get`。

### `templates/base/_convert.tpl`

- access：`read`
- operations：`consume` `base.string.normalize`、`base.string.enum`、`base.isFromYamlArrayError`。

### `templates/base/_k8s.tpl`

- access：`read`
- operations：`consume` `base.rfc`。

### `templates/base/_field.tpl`

- access：`read`
- operations：`consume` `base.field`。

### `templates/base/_types.tpl`

- access：`read`
- operations：`consume` `base.int.positive`、`base.slice`。

### `templates/base/_validate.tpl`

- access：`read`
- operations：`consume` `base.int.range`。

## 验证设计

- 在 `/tmp/sd-kube-chart/` 新建最小 application Chart，加载 `_PodFailurePolicyOnExitCodesRequirement.tpl`、真实 `templates/base/`（含本次新增的两个 `base.slice.*`），无 fixture，因为本模板不依赖未实现的子树。
- 字段顺序：三字段齐全时输出 `containerName`、`operator`、`values`；省略 `containerName` 时输出从 `operator` 开始。
- `containerName`：`worker-1` 通过；`Worker`、64 字符名、含下划线名中断；`"   "` 不输出且不失败。
- `operator`：`NotIn`、`in`、`NOTIN` 分别输出 `NotIn`、`In`、`NotIn`；缺失、`null`、`"   "`、`Equals` 分别中断，非枚举失败消息含 `In`、`NotIn`。
- `values` 类型：`[1, "137", 255]` 输出三项整数；`["0137"]` 输出 `137`；`[]`、`null`、缺失、空字符串与字符串、map 等非数组类型分别中断；含 `1.5`、`"1.5"`、`-1`、`"-1"`、`"+3"`、`""`、`"abc"` 分别中断；256 项中断并给出数量；1 项与 255 项通过。
- 零值：`In` + `[0, 137]` 中断；`in` + `[0]` 中断；`NotIn` + `[0, 137]` 通过并输出 `0`。
- 严格递增：`[1, 137, 255]` 通过且顺序一致；`[1, 1, 2]`、`[1, "1"]`、`[137, 1]` 分别中断。
- 输出范围：额外 `foo` 键不中断且不输出；成功输出不含 `onExitCodes`、`rules`、`status`、`apiVersion`、`kind`。
- 新增基础能力独立场景（同名最小 fixture 只加载 `base` 层）：`base.slice.ascending` 对 `[1 2 3]`、`[1 3]` 严格模式通过，对 `[1 1]`、`[3 2]` 中断，对非 slice 与含非数值元素中断；`base.slice.excludes` 对 `[1 2]` + `(list 0)` 通过，对 `[0 1]` + `(list 0)` 中断，对非 slice 入参中断。
- 静态检查两个写文件的注释位置、空白、冲突标记、块开闭与文件末尾换行；本 change 不声明完整 Chart 发布检查。
