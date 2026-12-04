# definitions.podFailurePolicyRule 设计

## 技术目标

- capability：`definitions.podFailurePolicyRule`
- artifact-type：Kubernetes 结构命名模板
- target：`templates/api-resources/Definitions/_PodFailurePolicyRule.tpl`

## 设计决策

### Decision: 单文件承载并经 base.field 输出

- requirements：`action 枚举渲染`、`字段顺序与输出范围`
- choice：全部逻辑写入 `templates/api-resources/Definitions/_PodFailurePolicyRule.tpl` 的单个 `define "definitions.podFailurePolicyRule"`；`action` 归一化完成后立即以 `base.field (list "action" $action "quote" $allows)` 输出，随后按互斥分支输出唯一生效的字段片段。
- rationale：`action` 在官方字段表中位于首位，先输出即可保证顺序，无需拼接片段变量；互斥字段在结构上只有一个出现，顺序由分支天然保证。

### Decision: 入口不设额外类型门禁

- requirements：`字段顺序与输出范围`
- choice：模板不在入口执行 `kindIs "map"` 判定，也不解析字符串简写；非 map 上下文由 `base.get` 的必填取值失败中断，`action` 为空时由本层空值判定中断。
- rationale：spec 只要求原生 map 输入与非 map 中断，未要求特定失败消息；本域 `toleration` 等模板同样把入口类型交由字段取值处理，增加入口门禁属于重复判断。

### Decision: action 三段归一

- requirements：`action 枚举渲染`
- choice：以 `include "base.get" (list . "action" (dict "required" true))` 取必填值，经 `base.string.normalize` 解码并 `trim`；结果为空时以 `[definitions.podFailurePolicyRule] action: required field is missing or empty` 中断；非空时经 `base.string.enum` 归一为官方拼写，再以 `base.field` 的允许值列表做大小写敏感终检。
- rationale：必填缺失与空数组类由 `base.get` 的必填模式覆盖；`null` 与显式空字符串由 `base.get` 或空值判断覆盖；仅空白字符串由字段层 `trim` 后的判空覆盖。非 string 输入由 `base.string.normalize` 中断并保留其前缀，与本域 `containerRestartRule` 的 `action` 处理一致。

### Decision: 按键存在的互斥计数

- requirements：`onExitCodes 与 onPodConditions 互斥必填`
- choice：对两个字段各执行一次 `include "base.get"`，以 `or (hasKey $ctx $field) (ne (trim $_rawYaml) "")` 作为出现信号；规范键存在即计入，或别名产生了非空序列化值同样计入。出现集合非空且长度不为 1 时中断：长度为 0 报「必须提供其中一个」，长度大于 1 时报「互斥」并列出实际出现的字段名。
- rationale：该双信号写法是本域 `envFromSource`、`probe` 已使用的既有互斥方案，能同时覆盖规范键存在（含 `null`、显式空 object、显式空 array）与仅提供别名两种入口，且不依赖 `fromYaml` 结果是否为空来判断类型。逐字段独立判定避免集中批量处理。

### Decision: 互斥字段的生效值恢复

- requirements：`onExitCodes 渲染与委托`、`onPodConditions 渲染与数量边界`
- choice：`base.get` 返回的 YAML 文本 `trim` 后非空时，用 `printf "v:\n%s" (indent 2 <文本>) | fromYaml` 包装并 `base.isFromYamlError` 排除错误，再 `index` 取出 `v` 作为生效值；文本为空时直接用 `get $ctx $field` 的原始值。生效值 `kindIs "invalid"` 时中断。
- rationale：`null` 在 `base.get` 中序列化为空文本，直接 `get` 才能拿到 `invalid` 以区分「空 array」与「null」；别名选中的值只能从序列化文本恢复。该包装恢复方式同为 `envFromSource`、`probe` 的既有做法。

### Decision: onExitCodes 空值拒绝与委托

- requirements：`onExitCodes 渲染与委托`
- choice：生效值不是 `map` 时以 `[definitions.podFailurePolicyRule] onExitCodes: must be object type` 中断；`map` 且长度为 0 时以 `must not be empty` 中断；其余原样作为上下文委托 `definitions.podFailurePolicyOnExitCodesRequirement`，结果经 `base.isFromYamlError` 排除错误后交 `base.field (list "onExitCodes" $rendered "base.map")`。
- rationale：spec 把 `null` 与空 object 定义为失败，`kindIs` 仅用于区分未经单一类型门禁的入参形态；子模板返回值的类型门禁交给 `base.map`，本层不重复 `kindIs`，也不对子模板返回内容做非空判断，保持消息归属在子模板。

### Decision: onPodConditions 数量门禁与逐项委托

- requirements：`onPodConditions 渲染与数量边界`
- choice：生效值不是 `slice` 时以 `[definitions.podFailurePolicyRule] onPodConditions: must be array type` 中断；长度不在 1 至 20 时以 `must contain 1-20 items, got '<n>'` 中断；随后 `range` 逐项要求 `kindIs "map"`，非 map 以 `onPodConditions[<index>]: must be map type, got '<kind>'` 中断，map 元素原样作为上下文委托 `definitions.podFailurePolicyOnPodConditionsPattern`，结果经 `base.isFromYamlError` 排除错误后追加，最终以 `base.field` 与 `base.slice` 输出。
- rationale：数量上限是本字段自身约束，与父模板 `rules` 的 20 无关；空 array 按 1 至 20 的下界拒绝，与 `containerRestartRuleOnExitCodes` 的 `values` 错误形态一致。逐项索引让失败定位到具体元素。

### Decision: 数量校验统一写法

- requirements：`onPodConditions 渲染与数量边界`；工程规则 `简化与改动边界`（复用既有表达、消除重复取值）
- choice：`onPodConditions` 与父模板 `rules` 都以 `$count := len <集合>` 取一次长度，再用同一条件 `or (lt $count 1) (gt $count 20)` 判断，失败消息复用 `$count`。
- rationale：两处同为 1-20 的闭区间约束，统一写法消除 `len` 的重复取值与「先 eq 0 再 gt 20」的两段判断；父模板空集合仍由 `base.get` 必填模式先中断，改写不改变其任何失败消息文案与前缀归属，属等价实现，不进入 spec。

### Decision: 删除不可达的空内容判断

- requirements：`definitions.podFailurePolicyRule 委托边界`（父模板侧）；工程规则 `简化与改动边界`（删除不可达分支）
- choice：删除父模板逐项委托后对 `$_rendered` 的 `if not $_rendered` 判断，只保留 `base.isFromYamlError` 解析保护；整体契约与字段注释同步删除「非空」要求，并说明 `action` 必填且恒输出的依据。
- rationale：`definitions.podFailurePolicyRule` 的 `action` 必填并通过 `base.field` 恒输出，其合法结果必然是非空 map，因此 `fromYaml` 成功时该分支永不可达。实测 fixture 返回空内容时旧分支给出 `returned empty output`，删除后该输入渲染为 `- {}`；真实子模板不存在「合法但空」的结果，故不构成行为回退。删除后与同域 `containerRestartRule` 只做解析保护的处理一致。

### Decision: 子模板错误只做解析保护

- requirements：`子模板委托边界`
- choice：仅对两个子模板的输出执行 `base.isFromYamlError` 解析保护，命中即以 `[definitions.podFailurePolicyRule] <字段>: invalid YAML output from <子模板>` 中断；不判断输出是否为空、不校验其内部字段，其余原样交给 `base.map`、`base.slice`。
- rationale：空内容与内部结构判定属于子模板契约；本层只保证自身输出可解析，避免与真实实现形成两套规则。

## 依赖契约

### Dependency: `base.get`

- availability：`existing`
- source：`templates/base/_get.tpl`
- operation：`consume`
- input：`list <上下文> "action" (dict "required" true)`；`list <上下文> "onExitCodes"`；`list <上下文> "onPodConditions"`。
- output：YAML 字符串；必填路径缺失或为空时中断，可选路径未命中时为空输出。
- ownership：依赖层负责数据源优先级、别名识别、必填校验与序列化；本层负责解码、互斥计数、数量校验与渲染。

### Dependency: `base.string.normalize`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`base.get` 返回的 `action` 原始文本。
- output：解码后的 string；空输入返回空字符串，非 string 标量或非法 YAML 标量时中断。
- ownership：只负责标量解码；本层负责 `trim`、空值判定与枚举归一。

### Dependency: `base.string.enum`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`list <已 trim 的 action> (list "Count" "FailIndex" "FailJob" "Ignore")`。
- output：允许值列表中的官方拼写；未命中时中断并给出允许值列表。
- ownership：只负责大小写不敏感归一；本层负责 trim 与最终枚举校验参数。

### Dependency: `base.field`

- availability：`existing`
- source：`templates/base/_field.tpl`
- operation：`consume`
- input：`list "action" <归一化 action> "quote" (list "Count" "FailIndex" "FailJob" "Ignore")`；`list "onExitCodes" <已恢复 map> "base.map"`；`list "onPodConditions" <已收集列表> "base.slice"`。
- output：带缩进的单字段 YAML；渲染模板类型非法或枚举未命中时中断。
- ownership：只负责字段序列化与枚举终检；本层负责字段生效条件与错误上下文。

### Dependency: `base.map`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：`onExitCodes` 子模板输出恢复后的非空 map。
- output：map YAML 文本；非 map 输入中断。
- ownership：提供最终类型门禁；本层负责先排除解析错误。

### Dependency: `base.slice`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：`PodFailurePolicyOnPodConditionsPattern` map 列表。
- output：列表 YAML 文本；非 slice 输入中断。
- ownership：提供最终类型门禁与整数归一化；本层负责元素收集与顺序保持。

### Dependency: `base.isFromYamlError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：包装恢复与子模板输出两处 `fromYaml` 的返回值。
- output：字符串布尔，仅错误 map 返回 `"true"`。
- ownership：只识别 Helm 的 `fromYaml` 错误形态；本层负责失败消息与后续分支。

### Dependency: `definitions.podFailurePolicyOnExitCodesRequirement`

- availability：`unavailable`
- source：无
- operation：`consume`
- input：`onExitCodes` 生效值恢复后的非空原生 map。
- output：可解析为 `PodFailurePolicyOnExitCodesRequirement` 字段片段的内容；当前 `define` 不存在，真实调用会中断渲染。
- ownership：该结构内部字段与校验由后续 change 实现；本 change 只负责形态门禁、调用与解析保护。

### Dependency: `definitions.podFailurePolicyOnPodConditionsPattern`

- availability：`unavailable`
- source：无
- operation：`consume`
- input：`onPodConditions` 中单个已恢复的 map 元素。
- output：可解析为 `PodFailurePolicyOnPodConditionsPattern` 字段片段的内容；当前 `define` 不存在，真实调用会中断渲染。
- ownership：该结构内部字段与校验由后续 change 实现；本 change 只负责元素类型门禁、调用与解析保护。

## 代码边界

### `templates/api-resources/Definitions/_PodFailurePolicyRule.tpl`

- access：`write`
- operations：`add` 文件本身、整体契约注释与 `define "definitions.podFailurePolicyRule"`。
- writable-scopes：新建文件的全部内容。

### `templates/api-resources/Definitions/_PodFailurePolicy.tpl`

- access：`write`
- operations：`update` `define "definitions.podFailurePolicy"` 中 `rules` 的数量校验闭环与逐项委托后的空内容判断及其字段注释，数量统一为 `$count` 单次取值与 `or (lt $count 1) (gt $count 20)` 条件，删除不可达的空输出分支。
- writable-scopes：`rules` 的数量校验语句、逐项委托后的空内容判断与其字段注释；元素类型门禁、无效 YAML 保护与 `base.slice` 输出保持不变。

### `templates/base/_get.tpl`

- access：`read`
- operations：`consume` `base.get`。

### `templates/base/_convert.tpl`

- access：`read`
- operations：`consume` `base.string.normalize`、`base.string.enum`、`base.isFromYamlError`。

### `templates/base/_field.tpl`

- access：`read`
- operations：`consume` `base.field`。

### `templates/base/_types.tpl`

- access：`read`
- operations：`consume` `base.map`、`base.slice`。

## 验证设计

- 在 `/tmp/sd-kube-chart/` 新建最小 application Chart，加载 `_PodFailurePolicyRule.tpl` 与真实 `templates/base/`，并为 `definitions.podFailurePolicyOnExitCodesRequirement`、`definitions.podFailurePolicyOnPodConditionsPattern` 提供同名 fixture；fixture 只回显上下文或返回固定 map，证明本层调用与分支行为，不证明子模板内部结构。
- `action` 有效：`FailJob`、`failindex`、`COUNT` 分别输出官方拼写且带引号；缺失、`null`、`"   "`、`Abort` 分别中断，非枚举失败消息包含四个合法值。
- 互斥：只给 `onExitCodes`、只给 `onPodConditions` 均渲染成功；并存、都缺失、`onExitCodes` 为 `null` 且并存 `onPodConditions`、提供非空 `onExitCodesAlias` 且并存 `onPodConditions` 分别中断并包含对应字段名。
- `onExitCodes`：原生 map 输出于同名字段；`{}`、`null`、string 分别中断并指出 `onExitCodes`。
- `onPodConditions`：1 项、3 项、20 项分别成功且顺序与输入一致；`[]`、21 项分别中断并给出数量；元素为 string 时中断并指出 `onPodConditions[<index>]`；string、number、object 输入中断并指出 `onPodConditions`。
- 父模板 `rules` 数量：加载真实 `_PodFailurePolicy.tpl` 与 `definitions.podFailurePolicyRule` 同名 fixture，20 项渲染成功、21 项以 `[definitions.podFailurePolicy] rules: must contain 1-20 items, got '21'` 中断、空数组仍由 `[base.get] 'rules'` 中断。
- 父模板逐项委托：真实子模板下 4 种 `action` 均渲染成功；fixture 返回非法 YAML 时以 `[definitions.podFailurePolicy] rules[<index>]: ... returned invalid YAML` 中断；不再验证空输出中断分支。
- 输出范围：额外 `foo` 键不导致中断且不输出；成功输出不含 `podFailurePolicy`、`rules`、`status`、`apiVersion`、`kind`。
- 静态检查两个写文件的注释位置、空白、冲突标记与文件末尾换行；本 change 不声明完整 Chart 发布检查。
