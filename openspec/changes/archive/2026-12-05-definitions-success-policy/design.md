# definitions.successPolicy 设计

## 技术目标

- capability：`definitions.successPolicy`
- artifact-type：Kubernetes 结构命名模板
- target：`templates/api-resources/Definitions/_SuccessPolicy.tpl`

## 设计决策

### Decision: 单文件单字段直出

- requirements：`definitions.successPolicy 字段渲染`
- choice：全部逻辑写入单个 `define`；`rules` 校验通过后立即以 `base.field` 输出，不累积片段变量。
- rationale：本地 v1.36 镜像中 `SuccessPolicy` 只有 `rules` 一个字段，官方字段表无顺序歧义，无需片段拼接或排序。

### Decision: 取值与数量边界对齐 definitions.podFailurePolicy

- requirements：`rules 取值与数量边界`
- choice：`base.get` 必填模式取值 → `fromYamlArray` → `base.isFromYamlArrayError` 排除解析错误 → 以 `or (lt $count 1) (gt $count 20)` 覆盖完整 1-20 区间并以本层前缀中断。
- rationale：spec 规定元素数量 MUST 为 1 至 20，判定条件与 `must contain 1-20 items` 文案必须同时覆盖区间两端，否则消息与实际校验不一致；`definitions.podFailurePolicy` 使用相同判定与同一文案，同域两个结构共享 `rules` 形态时保持逐行同构。实测 `rules: []` 由 `base.get` 必填校验先行中断（`[base.get] 'rules': required field is missing or empty`），`lt $count 1` 分支当前不可达；保留它是为了让判定与 spec 区间及文案严格对应，不引入额外可观察行为。

### Decision: 逐项委托仅做解析保护

- requirements：`rules 元素类型与逐项委托`
- choice：`range` 逐项 `kindIs "map"` 门禁后，以元素自身为上下文 `include "definitions.successPolicyRule"`，仅用 `fromYaml` + `base.isFromYamlError` 做解析保护并 `mustAppend` 收集，最终 `base.field` 的 `base.slice` 输出。
- rationale：与 `definitions.podFailurePolicy` 的委托形态逐行同构。`kindIs` 作用于未经 YAML 恢复的原始元素，属于核心能力契约允许的唯一用法。draft 明确要求不判断子模板返回内容是否为空，因此不引入空输出分支：该保证由未来的 `definitions.successPolicyRule` 契约承担，本层重复判断会与其职责重叠。

### Decision: 失败消息前缀按归属划分

- requirements：`输出范围与失败消息归属`
- choice：只在数量越界、元素非 map、委托结果非法 YAML 三处由本模板 `fail`，使用 `[definitions.successPolicy]` 前缀并携带 `rules` 或 `rules[<index>]`；`rules` 缺失、`null` 或 `[]` 由 `base.get` 必填模式中断，子模板失败保留其自身前缀。
- rationale：`base.get` 已对缺失、`null` 与空集合做出定位精确的报错，本层重复判空会与其职责重叠并改变前缀归属；spec 要求子模板消息不被包装，因此不在 `include` 外层改写错误文本。

## 依赖契约

### Dependency: `base.get`

- availability：`existing`
- source：`templates/base/_get.tpl`
- operation：`consume`
- input：`list <上下文> "rules" (dict "required" true)`。
- output：YAML 字符串；必填路径缺失或为空时中断，失败前缀为 `[base.get]`。
- ownership：依赖层负责数据源优先级、`<叶子>Alias` 识别、必填校验与序列化；本层负责 YAML 恢复、数量与元素结构校验、输出形态。

### Dependency: `base.isFromYamlArrayError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`fromYamlArray` 对 `rules` 原始文本的返回值。
- output：字符串布尔，仅数组解析错误返回 `"true"`。
- ownership：只识别 Helm 的数组解析错误形态；本层负责失败消息与后续分支。

### Dependency: `base.isFromYamlError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：单个元素委托结果经 `fromYaml` 的返回值。
- output：字符串布尔，仅 map 解析错误返回 `"true"`。
- ownership：只识别 Helm 的 map 解析错误形态；本层负责失败消息与收集逻辑。

### Dependency: `base.field`

- availability：`existing`
- source：`templates/base/_field.tpl`
- operation：`consume`
- input：`list "rules" <已收集的委托结果列表> "base.slice"`。
- output：带缩进的单字段 YAML；渲染模板类型非法时中断。
- ownership：只负责字段序列化；本层负责字段生效条件与错误上下文。

### Dependency: `base.slice`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：已收集的委托结果列表。
- output：列表 YAML 文本，渲染前递归归一化整数值 `float64`；非 slice 输入中断。
- ownership：提供最终类型门禁与数字归一化；本层负责元素收集与顺序保持。

### Dependency: `definitions.successPolicyRule`

- availability：`unavailable`
- source：无
- operation：`consume`
- input：`rules` 的单个原始 map 元素，以元素自身为上下文传入，不包装。
- output：可解析的 `SuccessPolicyRule` 字段片段 YAML；本 change 不提供实现，调用契约假定其合法结果可被 `fromYaml` 解析。
- ownership：由后续 change 实现并负责其字段校验、失败消息与非空保证；本层只负责元素类型门禁、逐项委托与 YAML 解析保护，不判断返回内容是否为空。

## 代码边界

### `templates/api-resources/Definitions/_SuccessPolicy.tpl`

- access：`write`
- operations：`add` 文件本身、整体契约注释与 `define "definitions.successPolicy"`。
- writable-scopes：新建文件的全部内容。

### `templates/base/_get.tpl`

- access：`read`
- operations：`consume` `base.get`。

### `templates/base/_convert.tpl`

- access：`read`
- operations：`consume` `base.isFromYamlArrayError`、`base.isFromYamlError`。

### `templates/base/_field.tpl`

- access：`read`
- operations：`consume` `base.field`。

### `templates/base/_types.tpl`

- access：`read`
- operations：`consume` `base.slice`。

## 验证设计

- 在 `/tmp/sd-kube-chart/` 新建最小 application Chart，加载 `_SuccessPolicy.tpl` 与真实 `templates/base/`，并为未实现的 `definitions.successPolicyRule` 提供同名最小 fixture；fixture 返回固定 map，只证明本模板的取值、数量门禁、逐项委托与解析保护行为，不证明子模板结构实现。
- 最小有效：`rules` 提供 1 个 map 元素时输出只含 `rules` 且含 1 项。
- 较完整有效：3 个元素验证顺序保持；20 个元素验证上限内可渲染。
- 关键失败：`rules` 缺失、`null`、`[]`、string、map、21 个元素、元素为 string、元素为 array、fixture 返回非法 YAML，分别中断并满足 spec 的前缀与路径归属；`rules` 缺失、`null` 与 `[]` 保留 `[base.get]` 前缀，其余使用 `[definitions.successPolicy]`。
- 空内容边界：fixture 返回空内容时本模板不中断。
- 输出范围：额外 `foo` 键不中断且不输出；成功输出不含 `successPolicy`、`apiVersion`、`kind`。
- 静态检查写文件的注释位置、空白、冲突标记、块开闭与文件末尾换行；本 change 不声明完整 Chart 发布检查。
