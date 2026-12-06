# 新增 core.limitRange 模板设计

## 技术目标

- capability：`core-limit-range`
- artifact-type：`helm-library-template`
- target：`core.limitRange`

## 设计决策

### Decision: 三层模板拆分

- requirements：`core.limitRange 顶层结构`、`core.limitRangeSpec limits 渲染`、`definitions.limitRangeItem type 校验`、`definitions.limitRangeItem 资源字段`、`definitions.limitRangeItem 资源键与数量`
- choice：`definitions.limitRangeItem` 放入 `templates/api-resources/Definitions/_LimitRangeItem.tpl`；`core.limitRangeSpec` 与 `core.limitRange` 分别放入 `templates/api-resources/Core/_LimitRangeSpec.tpl`、`templates/api-resources/Core/_LimitRange.tpl`。
- rationale：`LimitRangeItem` 是可跨资源复用的共享结构，归入同域共享结构层；`spec` 与顶层资源归入 Core 资源层，符合现有分层。

### Decision: 顶层结构与必填校验

- requirements：`core.limitRange 顶层结构`
- choice：固定输出 `apiVersion: "v1"` 与 `kind: "LimitRange"`；在根上下文原地注入 `_kind`、`_rkind` 为 `LimitRange` 并移除用户 `_pkind`，直接委托 `definitions.objectMeta` 渲染根上下文的 metadata 字段；用 `base.get` 必填模式读取 `spec`，经同一错误保护后委托 `core.limitRangeSpec`；两者委托结果为空时中断。
- rationale：沿用现有 Core 资源模板的固定身份、必填读取和子模板委托模式。

### Decision: limits 数组渲染

- requirements：`core.limitRangeSpec limits 渲染`
- choice：`core.limitRange` 把解析后的 `spec` map 作为 `.` 透传给 `core.limitRangeSpec`；该模板用 `base.get` 必填模式读取 `limits`，`fromYamlArray` 后以 `base.isFromYamlArrayError` 排除解析错误；逐项要求 map 并以其作为 `.` 委托 `definitions.limitRangeItem`，累积后用 `mustUniq` 去重、`mustCompact` 去除空结果，再以 `base.field` + `base.slice` 输出；最终为空时中断。
- rationale：保持首次出现顺序，并把元素结构校验交给 `limitRangeItem`。

### Decision: type 归一化

- requirements：`definitions.limitRangeItem type 校验`
- choice：用 `base.get` 必填模式读取 `type`，经 `base.string.normalize` 与 `trim` 后用 `base.string.enum` 归一化为官方值，最后由 `base.field` 按官方允许列表校验并输出。
- rationale：遵循枚举输入大小写不敏感、输出官方拼写的既有规则。

### Decision: 资源字段渲染

- requirements：`definitions.limitRangeItem 资源字段`、`definitions.limitRangeItem 资源键与数量`
- choice：在主模板中按官方顺序逐个以 `include "base.get" ... | fromYaml` 读取并恢复 `default`、`defaultRequest`、`max`、`maxLimitRequestRatio`、`min`，以 `base.isFromYamlError` 排除非 map 输入；空值与 null 解析为空 map 后由辅助模板省略字段；辅助模板逐键分类并归一化数量，最后用 `base.field` + `base.map` 输出非空结果；主模板最后渲染 `type`。
- rationale：五个字段处理闭环同构，辅助模板消除重复，同时保持字段级错误路径。

### Decision: 资源键分类与数量归一化

- requirements：`definitions.limitRangeItem 资源键与数量`
- choice：`cpu` 使用 cpu 类别，`memory` 使用 memory 类别，`ephemeral-storage` 与 `storage` 使用 storage 类别；扩展资源键按 `splitList "/"` 恰好两段且两段非空识别，使用 extended 类别；其余键跳过；数量统一委托 `base.quantity`，零值不做剔除。
- rationale：复用既有 Quantity 归一层；不调用 `definitions.resourceRequirements.field`，该模板仅服务容器 `resources`，与 LimitRange 无关。

## 依赖契约

### Dependency: `definitions.objectMeta`

- availability：existing
- source：`templates/api-resources/Definitions/_ObjectMeta.tpl`
- operation：consume
- input：根上下文 map，含 `_kind=LimitRange`、`_rkind=LimitRange` 与 `name`、`fullname`、`labels`、`annotations`、`namespace` 等 metadata 字段；`spec` 等无关键被忽略。
- output：可嵌入 `metadata` 的 ObjectMeta YAML 字段片段；名称缺失或字段非法时中断。
- ownership：本层负责根上下文身份注入与委托结果空值判断；`definitions.objectMeta` 负责 metadata 字段校验和渲染。

### Dependency: `base.get`

- availability：existing
- source：`templates/base/_get.tpl`
- operation：consume
- input：`list [上下文, 点分路径, 可选选项 dict]`；必填字段使用 `required=true`。
- output：可交给 `fromYaml` 或 `fromYamlArray` 的 YAML 字符串；必填缺失或为空时中断。
- ownership：本层负责字段路径选择和必填语义；`base.get` 负责取值、合并与类型转换。

### Dependency: `base.field`

- availability：existing
- source：`templates/base/_field.tpl`
- operation：consume
- input：`list [key, value, 渲染模板, 可选允许值列表]`；map/list 使用 `base.map`/`base.slice`，枚举使用 `base.string` 与官方允许列表。
- output：单个 YAML 字段或空内容；枚举不在允许列表时中断。
- ownership：本层负责字段生效条件和值归一化；`base.field` 负责最终字段渲染与枚举门禁。

### Dependency: `base.map`

- availability：existing
- source：`templates/base/_types.tpl`
- operation：consume
- input：map。
- output：map 的 YAML 文本；非 map 时中断。
- ownership：本层只传入已恢复并归一化的 map。

### Dependency: `base.slice`

- availability：existing
- source：`templates/base/_types.tpl`
- operation：consume
- input：list。
- output：list 的 YAML 文本；非 list 时中断。
- ownership：本层只传入已渲染的 list。

### Dependency: `base.quantity`

- availability：existing
- source：`templates/base/_k8s.tpl`
- operation：consume
- input：`list [value, category]`，category 为 `cpu`、`memory`、`storage` 或 `extended`。
- output：归一化后的 Quantity 值；cpu/memory/storage 返回字符串，extended 返回非负 int；非法格式或类型时中断。
- ownership：本层负责按资源键选择类别；`base.quantity` 负责格式、单位与零值归一化。

### Dependency: `base.string.normalize`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- input：`base.get` 返回的 YAML 标量文本。
- output：解码后的 string；非 string 或非法标量时中断。
- ownership：本层负责 `trim` 与枚举归一化流程。

### Dependency: `base.string.enum`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- input：`list [value, 允许值列表]`。
- output：匹配到的官方拼写；未匹配时中断并给出范围。
- ownership：本层负责提供三种官方 `type` 值；`base.string.enum` 负责大小写不敏感匹配。

### Dependency: `base.isFromYamlError`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- input：`fromYaml` 返回值。
- output：`"true"` 或 `"false"`。
- ownership：本层负责在错误时以自身模板前缀中断。

### Dependency: `base.isFromYamlArrayError`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- input：`fromYamlArray` 返回值。
- output：`"true"` 或 `"false"`。
- ownership：本层负责在错误时以自身模板前缀中断。

## 代码边界

### `templates/api-resources/Definitions/_LimitRangeItem.tpl`

- access：write
- operations：add `definitions.limitRangeItem`、add `definitions.limitRangeItem.field`
- writable-scopes：`definitions.limitRangeItem`、`definitions.limitRangeItem.field`

### `templates/api-resources/Core/_LimitRangeSpec.tpl`

- access：write
- operations：add `core.limitRangeSpec`
- writable-scopes：`core.limitRangeSpec`

### `templates/api-resources/Core/_LimitRange.tpl`

- access：write
- operations：add `core.limitRange`
- writable-scopes：`core.limitRange`

### `templates/api-resources/Definitions/_ObjectMeta.tpl`

- access：read
- operations：consume `definitions.objectMeta`

### `templates/base/_get.tpl`

- access：read
- operations：consume `base.get`

### `templates/base/_field.tpl`

- access：read
- operations：consume `base.field`

### `templates/base/_types.tpl`

- access：read
- operations：consume `base.map`、`base.slice`

### `templates/base/_k8s.tpl`

- access：read
- operations：consume `base.quantity`

### `templates/base/_convert.tpl`

- access：read
- operations：consume `base.string.normalize`、`base.string.enum`、`base.isFromYamlError`、`base.isFromYamlArrayError`

## 验证设计

- 在 `/tmp/sd-kube-chart/` 新建最小 application Chart，依赖当前 library Chart，仅加载本 change 模板及既有 base/definitions 依赖。
- 最小有效场景：根上下文提供 `name` 与单条 `limits`（仅 `type`），断言四个顶层字段及顺序。
- 完整有效场景：三种 `type`、五个资源字段、`cpu`/`memory`/`ephemeral-storage`/`storage`/扩展资源键、零值、未知字段与未知资源键忽略、枚举大小写归一化、重复项去重（含仅 `type` 大小写不同的重复），并断言字段顺序。
- 关键失败场景：名称字段缺失、`spec`/`limits`/`type` 缺失或为空、`spec` 非 object、`limits` 非数组或空数组、`limits` 元素非 map、资源字段非 object、非法 `type`、非法数量。
