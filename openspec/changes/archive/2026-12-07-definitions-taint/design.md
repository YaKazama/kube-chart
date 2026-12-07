# definitions.taint 设计

## 技术目标

- capability：`definitions.taint`
- artifact-type：Helm library 共享结构模板
- target：`templates/api-resources/Definitions/_Taint.tpl`

## 设计决策

### Decision: 模板位置与字段顺序

- requirements：`单个 Taint 字段片段渲染`
- choice：新增 `templates/api-resources/Definitions/_Taint.tpl`，定义 `definitions.taint`；只读取 `effect`、`key`、`timeAdded`、`value`，并按该顺序逐字段渲染。
- rationale：Kubernetes v1.36 Taint 字段表顺序已由本地 API 镜像确认；Definitions 层承载跨资源复用的原生结构。

### Decision: 必填字段与空值处理

- requirements：`必填字段与 effect 枚举`
- choice：`effect`、`key` 通过 `base.get` 必填模式取值，经 `base.string.normalize` 解码并 trim；trim 后为空时 fail。`value` 同样解码并 trim，trim 后为空时省略，非空时输出 trim 后的值。`value`、`timeAdded` 缺失、null、空字符串或仅空白时省略。空 map 因 `effect` 必填而中断。
- rationale：`helm-templates.md` 要求必填字段使用 `required=true` 并尽早失败；同域模板 `_EnvVar.tpl`、`_KeyToPath.tpl` 采用相同模式。

### Decision: effect 枚举归一化

- requirements：`必填字段与 effect 枚举`
- choice：允许值列表为 `NoExecute`、`NoSchedule`、`PreferNoSchedule`；输入经 `base.string.enum` 大小写不敏感归一化，再由 `base.field` 以 `quote` 与允许值列表输出。
- rationale：本地 v1.36 API 镜像列出的合法值；`helm-templates.md` 要求用户输入大小写不敏感归一化后由 `base.field` 做大小写敏感校验。

### Decision: timeAdded 标量解码与时间校验

- requirements：`timeAdded 时间处理`
- choice：`base.get` 取原始文本并 trim；原始文本为空时省略。否则经 `base.scalar` 恢复 `kind` 与 `value`，将 `value` trim 后交给 `base.time`，trim 后为空时省略，最后由 `base.field` 的 `quote` 输出。`base.time` 失败时保留其失败信息。
- rationale：`base.get` 对时间戳字符串输出带引号的 YAML 文本，直接传给 `base.time` 不会匹配；`base.scalar` 负责一次标量解码。整数与整数文本按 `base.time` 的整数分支转换为 Go duration。

### Decision: 时间正则扩展

- requirements：`base.time 的 RFC3339 支持`
- choice：将 `templates/base/_env.tpl` 的 `K8S.TIME` 更新为 `^([-+]?(\\d+(\\.\\d+)?(ns|us|µs|μs|ms|s|m|h))+|[0-9]{4}-(0[1-9]|1[0-2])-(0[1-9]|[12][0-9]|3[01])T([01][0-9]|2[0-3]):[0-5][0-9]:[0-5][0-9](\\.[0-9]+)?(Z|[+-]([01][0-9]|2[0-3]):[0-5][0-9]))$`；`base.time` 的 K8S.TIME 分支保持原样透传，契约注释同时说明兼容 `metav1.Time` 与 `metav1.Duration`。
- rationale：`base.time` 在本次变更前无调用方，`K8S.TIME` 仅由其使用；扩展既有常量不影响其他字段。RFC3339 分支按数值范围校验日期、时间与偏移，不做日历合法性校验。

### Decision: base.time 整数转换修正

- requirements：`base.time 的 RFC3339 支持`
- choice：将 `base.time` 的两处 `duration (int .)` 改为 `duration (int64 .)`，使 int、int64、整数 float64 与整数文本按秒数输出 Go duration；非整数 float64 中断；Go duration 与 RFC3339 分支不变。
- rationale：Sprig `duration` 只接受 string 与 int64，Go `int` 输入输出 `0s`；spec 要求整数秒 `300` 输出 `5m0s`。非整数 float64 截断会丢精度，与字符串路径不一致，故一并中断。

## 依赖契约

### Dependency: `base.get`

- availability：`existing`
- source：`templates/base/_get.tpl`
- operation：`consume`
- input：`list [ctx, "<field>"]`；`effect`、`key` 使用 `dict "required" true`，`value`、`timeAdded` 使用默认选项。
- output：可 `fromYaml` 恢复的 YAML 字符串；必填缺失或为空时中断。
- ownership：取值、别名、数据源优先级与必填检查由 `base.get` 负责；本模板负责字段语义与空值省略。

### Dependency: `base.string.normalize`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`base.get` 返回的 YAML 标量文本。
- output：解码后的 string；非 string 或非法标量中断。
- ownership：标量解码与类型门禁由该模板负责；trim、必填判断与渲染由本模板负责。

### Dependency: `base.string.enum`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`list [string, allows]`，`allows` 为官方枚举列表。
- output：允许值中的官方拼写；未命中时中断。
- ownership：大小写不敏感归一化由该模板负责；取值与 trim 由本模板负责。

### Dependency: `base.field`

- availability：`existing`
- source：`templates/base/_field.tpl`
- operation：`consume`
- input：`list [key, value, "quote", allows?]`。
- output：YAML 键值对；空值不输出；枚举不在允许列表时中断。
- ownership：引号、枚举与单字段序列化由 `base.field` 负责；字段生效与输出顺序由本模板负责。

### Dependency: `base.scalar`

- availability：`existing`
- source：`templates/base/_scalar.tpl`
- operation：`consume`
- input：`base.get` 返回的 YAML 标量文本。
- output：含 `kind` 与 `value` 的 map；map、list 与非法标量中断。
- ownership：标量解码与类型分类由该模板负责；时间语义由 `base.time` 负责。

### Dependency: `base.time`

- availability：`existing`
- source：`templates/base/_k8s.tpl`
- operation：`update`
- input：秒数、整数文本、Go duration（含 `µs`/`μs`）或 RFC3339 时间字符串。
- output：Go duration 字符串或原样时间字符串；非整数数字与非法输入中断。
- ownership：时间格式校验、整数转换、非整数门禁与 RFC3339 透传由该模板负责；空值省略与输出引号由本模板负责。

### Dependency: `base.env`

- availability：`existing`
- source：`templates/base/_env.tpl`
- operation：`update`
- input：无；`include "base.env" "" | fromYaml`。
- output：常量 map，其中 `K8S.TIME` 扩展为 Go duration 与 RFC3339 的联合匹配。
- ownership：正则常量定义由 `base.env` 负责；`base.time` 只消费该常量。

## 代码边界

### `templates/base/_env.tpl`

- access：`write`
- operations：更新 `K8S.TIME` 常量值（Go duration 含 `µs`/`μs` 与 RFC3339）
- writable-scopes：`K8S.TIME` 键的字符串值

### `templates/base/_k8s.tpl`

- access：`write`
- operations：更新 `base.time` 的整数转换、非整数 float64 门禁与契约注释中的时间格式及边界说明
- writable-scopes：`base.time` 的两处 `duration` 整数转换、非整数 float64 门禁与紧邻契约注释块

### `templates/api-resources/Definitions/_Taint.tpl`

- access：`write`
- operations：新增 `definitions.taint`
- writable-scopes：新文件全部内容

### `templates/api-resources/Core/_NodeSpec.tpl`

- access：`read`
- operations：确认 `definitions.taint` 以单个 taint map 为上下文并解析其 YAML 输出

## 验证设计

- 在 `/tmp/sd-kube-chart/` 新建最小 application Chart，加载真实 `templates/base/` 必要依赖、被修改的 `_env.tpl`、`_k8s.tpl`、新增 `_Taint.tpl` 与真实 `_NodeSpec.tpl`；不得用同名 fixture 替代被修改的 `_env.tpl`。
- `base.time` 场景：RFC3339（含小数秒与偏移）、Go duration（含 `µs` 与 `μs`）、整数秒、整数文本、非整数数字与非法字符串。
- `definitions.taint` 有效场景：最小输入、完整输入、可选字段空值、未声明字段忽略。
- `definitions.taint` 失败场景：空 map、缺失或空白 `effect`/`key`、非法 `effect`、非法 `timeAdded`。
- `core.nodeSpec` 集成场景：`taints` 缺省、合法项渲染与必填失败。
