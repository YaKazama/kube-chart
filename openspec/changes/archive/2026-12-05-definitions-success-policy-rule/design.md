# definitions.successPolicyRule 设计

## 技术目标

- capability：`definitions.successPolicyRule`
- artifact-type：Kubernetes 结构命名模板
- target：`templates/api-resources/Definitions/_SuccessPolicyRule.tpl`

- capability：`definitions.successPolicy` 的 `completions` 传递
- artifact-type：既有结构模板的委托契约扩展
- target：`templates/api-resources/Definitions/_SuccessPolicy.tpl` 中的 `define "definitions.successPolicy"`

- capability：`batch.jobSpec` 的 `completions` 注入
- artifact-type：既有资源模板的委托契约扩展
- target：`templates/api-resources/Batch/_JobSpec.tpl` 中 `successPolicy` 字段处理闭环

## 设计决策

### Decision: 单文件按官方顺序串行输出

- requirements：`definitions.successPolicyRule 字段渲染`
- choice：全部逻辑写入单个 `define`；按 `succeededCount` → `succeededIndexes` 顺序"先算后输出"，每字段判定通过后立即以 `base.field` 输出。
- rationale：本地 v1.36 镜像中 `SuccessPolicyRule` 字段表顺序为 `succeededCount`、`succeededIndexes`，与校验顺序一致；串行输出天然满足顺序约束，无需片段拼接。

### Decision: succeededCount 复用正整数能力并显式拒绝 0

- requirements：`succeededCount 取值边界`
- choice：`base.get` 取值并默认识别同级别名 → `base.scalar` 按 YAML 标量分类（string 分支 `trim`，int/int64/float64 分支取文本，invalid 视为未提供）→ 空值省略 → `base.int.range (list <int> 1)` 拒绝小于 1 → `base.field` 以 `base.int` 输出。
- rationale：已实测 `base.int.positive` 接受 `0`，无法表达「必须大于 0」；`base.int.range` 的闭区间下界 1 正好拒绝 `0` 与负数，并给出区间信息。`succeededCount` 是 integer 字段，原生整数在 `base.get` 输出中保持为未加引号的 YAML 标量，若先交 `base.string.normalize` 会以其 `expected string` 中断（实测 `succeededCount: 1` 失败）；因此先用 `base.scalar` 做标量分类，再按 kind 分流，可同时接受原生整数、纯十进制文本与整数值 `float64`，与 `batch.jobSpec` 的整数字段处理保持一致。

### Decision: succeededIndexes 用既正常量做逐段校验

- requirements：`succeededIndexes 格式校验`
- choice：`trim` 去除首尾空白后以 `nospace` 比对拒绝任何内部空白；`splitList ","` 分段后用既正常量 `TYPES.POSITIVE_INT` 校验每段数字文本；`splitList "-"` 判定单值或区间；区间两端用 `base.int` 归一化后比较 `a <= b`。
- rationale：工程规则禁止业务模板内联或复制正则，`base.env` 的 `TYPES.POSITIVE_INT`（`^\d+$`）是现成的非负整数常量，直接读取即可，无需新增常量。`nospace` 覆盖空格、制表符等全部空白；必须先 `trim` 再比对，否则首尾空白会被误报为格式错误，而字段本身按「空值不渲染」处理。段内为空、`-1`、`1-`、`1-2-3` 都由段数或 `TYPES.POSITIVE_INT` 不匹配自然拒绝，无需额外分支。非字符串标量（例如未加引号的 `0`）由 `base.string.normalize` 按既有字符串字段约定中断，本层不做类型强转。

### Decision: 索引去重总数用增量区间合并

- requirements：`succeededCount 与 succeededIndexes 数量关系`
- choice：把每段解析为 `dict "start" <int> "end" <int>`，逐个并入已合并集合：与现有区间相交则扩展当前区间并继续比较其余区间，不相交则保留；最后按 `Σ(end - start + 1)` 求和。
- rationale：Sprig 没有数值排序，`sortAlpha` 对数字按字典序排序会得到错误结果；增量合并无需排序即可得到正确的并集大小，且复杂度只与段数有关，不随索引跨度增长。若改为逐索引展开，区间 `0-2147483646` 会产生不可接受的渲染开销。

### Decision: 字段存在性完全由取值结果判定

- requirements：`definitions.successPolicyRule 字段渲染`
- choice：`succeededIndexes` 以 `base.get` 取值、`base.string.normalize` 解码并 `trim` 后的非空结果作为「已提供」判据；`succeededCount` 以 `base.scalar` 分类后非 `invalid` 且文本非空作为判据；两者都为空时以本层前缀报「至少需要其一」。
- rationale：`base.get` 已持有数据源优先级（上下文自身 > `.Context` > `.Values` > `.Values.global`）、`<叶子>Alias` 识别与显式 `null` 的空值语义，本层用 `hasKey` 另建判据会重复公共能力，且只查直接 map 会漏判经 `.Values`、`.Context` 提供的字段。两个字段的判据差异只来自类型：`succeededCount` 是 integer，需经 `base.scalar` 才能同时容纳原生整数与文本；`succeededIndexes` 是 string，直接用 `base.string.normalize`。统一按取值结果判定后，缺失、`null`、空字符串与仅空白四种情况走同一条「未提供」路径，与 draft 的「全部可选，为空时不渲染」一致；两者同时为空才触发官方「至少其一」的中断。

### Decision: completions 逐层注入而非读取全局上下文

- requirements：`succeededIndexes 索引上界`
- choice：`batch.jobSpec` 在 `successPolicy` 非空分支内解析 `completions`（缺失取 1），以 `set` 写入 `successPolicy` map 后再委托；`definitions.successPolicy` 读取该键，对每个规则元素 `mustDeepCopy` 后 `set "completions"` 再委托子模板；`definitions.successPolicyRule` 通过 `base.get` 读取，缺失时默认 1。
- rationale：已实测当前委托链只传 `successPolicy` 子 map 与单个规则 map，子模板上下文中不存在 `completions`、`Values` 或 `Context` 键，`base.get` 无法回溯到 `batch.jobSpec` 的同层字段。`$successPolicy` 由 `fromYaml` 新建，属于本层可写对象；规则元素来自 `rules` 数组，必须先 `mustDeepCopy` 才不会修改调用方输入。注入点放在非空判定之后，避免新增键把空 map 变成非空而改变既有省略行为。

### Decision: 失败消息前缀按校验阶段划分

- requirements：`校验顺序与失败消息归属`
- choice：字段存在性、`succeededIndexes` 空值与格式、区间倒置、上界、跨字段数量比较由本模板 `fail`，使用 `[definitions.successPolicyRule]` 前缀并携带字段路径；`succeededCount` 的标量分类、整数解析与区间校验委托 `base.scalar`、`base.int`、`base.int.range`，保留其自身前缀。
- rationale：`succeededCount` 的类型与范围判定已由既有能力表达，本层重复实现会与其职责重叠；而 `succeededIndexes` 的格式规则是本结构独有语义，必须由本层持有并给出精确路径。

## 依赖契约

### Dependency: `base.get`

- availability：`existing`
- source：`templates/base/_get.tpl`
- operation：`consume`
- input：`list <上下文> "succeededCount"`；`list <上下文> "succeededIndexes"`；`list <上下文> "completions"`；`_JobSpec.tpl` 中为 `list <上下文> "completions" (dict "allowEmpty" false)`。
- output：YAML 字符串；路径未命中时为空输出。
- ownership：依赖层负责数据源优先级与别名识别；本层负责解码、空值判定与结构校验。

### Dependency: `base.string.normalize`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`base.get` 返回的 `succeededIndexes` 原始文本。
- output：解码后的 string；空输入返回空字符串，非 string 标量或非法 YAML 标量时中断。
- ownership：只负责标量解码；本层负责 `trim` 与后续判定。

### Dependency: `base.scalar`

- availability：`existing`
- source：`templates/base/_scalar.tpl`
- operation：`consume`
- input：`base.get` 返回的 `succeededCount` 原始文本。
- output：含 `kind` 与 `value` 的 map；string/int/int64/float64 分支给出文本，`null` 与空输入给出 `kind: invalid`，map、list 或非法标量中断。
- ownership：只负责 YAML 标量解码与类型分类；本层负责按 kind 分流、空值省略与区间校验。

### Dependency: `base.int`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：已通过 `TYPES.POSITIVE_INT` 校验的索引文本。
- output：去前导零的十进制整数文本；非法输入或其自身范围错误时中断。
- ownership：只负责整数归一化与 int64 范围；本层负责先做格式门禁，避免其错误消息替代本层定位。

### Dependency: `base.int.range`

- availability：`existing`
- source：`templates/base/_validate.tpl`
- operation：`consume`
- input：`list <succeededCount 整数值> 1`。
- output：校验通过的数值；小于 1 时中断并给出区间。
- ownership：只负责数值区间校验；本层负责传入归一化值与失败上下文。

### Dependency: `base.field`

- availability：`existing`
- source：`templates/base/_field.tpl`
- operation：`consume`
- input：`list "succeededCount" <int> "base.int"`；`list "succeededIndexes" <原始文本> "quote"`。
- output：带缩进的单字段 YAML；渲染模板类型非法时中断。
- ownership：只负责字段序列化与引号标记；本层负责字段生效条件。

### Dependency: `base.env`

- availability：`existing`
- source：`templates/base/_env.tpl`
- operation：`consume`
- input：空字符串占位。
- output：可由 `fromYaml` 恢复的常量 Map；本层只读取 `TYPES.POSITIVE_INT`。
- ownership：只提供常量；本层负责 `fromYaml` 恢复与匹配判定。

### Dependency: `definitions.successPolicyRule`

- availability：`unavailable`
- source：无
- operation：`add`
- input：单个规则 map，可额外携带 `completions`（integer）控制键。
- output：可解析的 `SuccessPolicyRule` 字段片段 YAML；上下文同时提供两个字段时两者至少其一生效，任一校验失败时中断并给出 `[definitions.successPolicyRule]` 前缀。
- ownership：本 change 在 `templates/api-resources/Definitions/_SuccessPolicyRule.tpl` 新增。

## 代码边界

### `templates/api-resources/Definitions/_SuccessPolicyRule.tpl`

- access：`write`
- operations：`add` 文件本身、整体契约注释与 `define "definitions.successPolicyRule"`。
- writable-scopes：新建文件的全部内容。

### `templates/api-resources/Definitions/_SuccessPolicy.tpl`

- access：`write`
- operations：`update` `define "definitions.successPolicy"` 中 `rules` 逐项委托段：读取 `completions` 并对每个规则元素 `mustDeepCopy` 后注入该键；同步更新整体契约中 `rules` 的行为说明与入参说明。
- writable-scopes：`define "definitions.successPolicy"` 内 `rules` 处理闭环与紧邻该闭环的字段注释；文件整体契约注释中 `rules` 与入参两个条目。

### `templates/api-resources/Batch/_JobSpec.tpl`

- access：`write`
- operations：`update` `successPolicy` 字段处理闭环：在非空分支内解析 `completions`（缺失取 1）并注入 `$successPolicy`；同步更新该字段注释与整体契约中的 `successPolicy` 条目。
- writable-scopes：`successPolicy` 字段处理闭环及其字段注释；文件整体契约注释中 `successPolicy` 一个条目。

### `templates/base/_get.tpl`

- access：`read`
- operations：`consume` `base.get`。

### `templates/base/_convert.tpl`

- access：`read`
- operations：`consume` `base.string.normalize`。

### `templates/base/_scalar.tpl`

- access：`read`
- operations：`consume` `base.scalar`。

### `templates/base/_types.tpl`

- access：`read`
- operations：`consume` `base.int`。

### `templates/base/_validate.tpl`

- access：`read`
- operations：`consume` `base.int.range`。

### `templates/base/_field.tpl`

- access：`read`
- operations：`consume` `base.field`。

### `templates/base/_env.tpl`

- access：`read`
- operations：`consume` `base.env` 常量 `TYPES.POSITIVE_INT`。

## 验证设计

- 在 `/tmp/sd-kube-chart/` 新建最小 application Chart，加载真实 `templates/base/`、`_SuccessPolicyRule.tpl`、`_SuccessPolicy.tpl`、`_JobSpec.tpl`，并为 `core.podTemplateSpec` 与 `definitions.podFailurePolicy` 提供同名 fixture（`batch.jobSpec` 的 `template` 必填，且 `podFailurePolicy` 不在本 change 范围）；fixture 只证明本 change 模板的调用与数据流，不证明被 fixture 替代的实现。
- `succeededCount`：`1`（原生整数）、`"3"`、`3.0` 渲染成功；`0`、`"0"`、`-1`、`1.5`、`"1.5"` 中断。
- 输出顺序与范围：两字段齐全时先 `succeededCount` 后 `succeededIndexes`，且 `succeededIndexes` 带引号；输出不含 `completions`、`successPolicy`、`rules`、`apiVersion`、`kind`。
- `succeededIndexes` 格式：`0`、`0,2-4`、`3-3` 通过；`"0, 2-4"`、`"0;2"`、`"a"`、`"+1"`、`"0,,2"`、`"0,"`、`"5-2"`、`"1-2-3"`、`"-1"` 中断并指出 `succeededIndexes`；未加引号的 `0` 由标量解码中断。
- 上界：`completions` 为 `3` 时 `0,2` 通过、`0,3` 与 `1-3` 中断；未提供 `completions` 时 `0` 通过、`1` 中断；`completions` 为 `0` 时 `0` 中断。
- 跨字段数量：`0-2`+`3`、`0-4`+`2`、`0-2,1-3`+`4` 通过；`0-2`+`4`、`0-2,1-3`+`5` 中断。
- 存在性与顺序：两字段均缺失、或仅提供空值（`succeededCount: ""`、`succeededIndexes: ""`、`succeededIndexes: "   "`）时中断并报「至少需要其一」；`succeededCount` 为 `0` 且 `succeededIndexes` 为 `5-2` 时先报 `succeededCount` 范围失败。
- 数据源与别名：`succeededIndexes` 经 `.Values` 提供时与经上下文直接提供行为一致；`succeededCountAlias` 与 `succeededIndexesAlias` 生效。
- 集成路径：`batch.jobSpec` 中 `successPolicy` 提供 `rules` 与同层 `completions` 时，最终渲染的 `succeededIndexes` 按该 `completions` 校验；`completions` 缺失时按 1 校验。
- 静态检查三个写文件的注释位置、空白、冲突标记、块开闭与文件末尾换行；本 change 不声明完整 Chart 发布检查。
