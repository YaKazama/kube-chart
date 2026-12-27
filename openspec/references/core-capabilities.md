# 核心模板能力调用契约

本文件定义资源模板和共享结构模板调用核心命名模板的实现契约，由 [`rules/helm-templates.md`](../rules/helm-templates.md) 引用。用户变更触及核心能力的输出或失败行为时，必须按 [`工作流`](../workflow.md) 建立或修改对应能力规格。

只允许调用 [`templates/base/`](../../templates/base/) 中真实存在或已由当前变更规格引入的命名模板。可以保留明确标记的预留扩展协议，用于约束后续能力；预留协议不是当前可调用实现，也不能替代能力规格和实际验证。

## `base.get`

- 调用格式为 `list <上下文> <点分路径> [(dict "type" <强制类型> "allowEmpty" <允许显式空字符串> "required" <必填校验> "alias" <别名> "mergeMode" <合并模式> "debug" <调试>)]`；上下文和点分路径必填，选项 dict 可省略且省略等价于空 dict，list 只允许 2 或 3 项。选项键严格区分大小写，未列出的键必须中断。
- 业务模板对规格定义为必填的字段必须传 `required=true`，可选字段省略该选项或使用默认 `false`；不得用 `false` 规避必填语义，也不得对可选字段传 `true`。字段层判空只用于补充 `base.get` 不覆盖的仅空白字符串等边界。
- 数据源优先级为输入上下文本身 > `.Context` > `.Values` > `.Values.global`。Helm CLI 覆盖已由 Helm 合并进 `.Values`，不得虚构独立的 CLI 数据源。
- 别名默认为 `true`，`dict "alias" false` 关闭。启用时，每个数据源内按 `_alias` 映射表项 > 同级 `<叶子>Alias` > 规范键的顺序取值，但不改变数据源优先级。`_alias` 是数据源根上的保留键，键为相对该数据源的规范点分路径，值为候选路径 string 或 string 列表；候选按顺序单跳解析并取首个非空值，不再套用 `_alias` 或派生 `<叶子>Alias`；候选全部为空或缺失时回退同级 `<叶子>Alias`，再回退规范键；`_alias` 仅作用于声明它的当前数据源，不跨调用链透传，读取 `_alias` 自身时禁用别名派生。同级 `<叶子>Alias` 只读叶子同级键，不扫描父 Map、不做递归链，叶子本身以 `Alias` 结尾时不派生；同源内非空别名整体覆盖规范键，别名空或缺失时回退规范键，两者均缺失时跳过当前数据源；同源不合并 Map、不做类型类别冲突校验，别名选中的值直接进入后续取值与合并。业务模板仅在必须按字面键读取内部私有控制字段时关闭别名，其余场景使用默认别名，关闭时只传 `alias=false`。
- `_alias` 不是 map，或表项值不是 string / string 列表、为空字符串、为空列表、候选路径非法时，立即以 `[base.get]` 前缀中断；`debug=true` 时输出 `_alias` 命中项、候选序号与最终命中数据源。
- 强制类型只允许 `int`、`int64`、`float64`、`atoi`、`toString`、`toStrings`、`toDecimal`、`quote` 或 `squote`；不需要转换时省略 `type` 或传空字符串。
- 同一路径按数据源优先级读取：未显式指定合并模式时，标量取首个非空命中值，object 与 array 沿该顺序合并，低优先级来源不得覆盖高优先级来源。`mergeMode` 保留供显式选择：map 的 `left` 保留高优先级值、`right` 由低优先级覆盖；list 的 `concat` 按顺序拼接去重、`replace` 由后命中的非空 list 替换。非空合并模式必须匹配目标集合类型，map 与 list 的合法值不得混用。
- 入参数量少于 2 或多于 3、选项 dict 非 dict、出现未知键、选项值类型错误、路径为空或强制类型/合并模式不在合法集合内时立即中断；`type` 非法值的失败信息必须包含允许类型集合；合并模式按首个命中的集合类型校验。
- 调用方确需在同一目标上合并多个来源时，按 [`数据合并`](template-snippets.md#数据合并) 约定显式合并：object 使用 `mustMergeOverwrite`，array 按官方 patch merge key 转 dict 合并后再转回 list，string 与其他基本类型由新值覆盖旧值。
- 所有集合读取和合并必须基于 `mustDeepCopy`，不得修改输入上下文、`.Values` 或共享集合。
- 返回值是 YAML 字符串；basic 分支的整数值 float64 以十进制整数文本输出，避免科学计数法；bool 可直接比较，map/list 按 YAML 解析保护使用 `fromYaml`/`fromYamlArray`。调用方不得对返回字符串精确比较 `"{}"`、`"[]"` 或 `"null"` 判断集合空值；必须先恢复并排除解析错误，再按字段生效条件直接使用集合，或用 `empty`、`len` 判断。单一目标类型和多类型输入的类型处理遵循 YAML 解析保护。
- 非必填路径全部缺失时返回空输出，不得假定会返回目标类型零值；必填路径缺失或按契约为空时必须失败。
- `allowEmpty` 默认为 `true`。为 `false` 时，去除首尾空白后为空的 string 叶子值（别名或规范键）按未命中处理并记录，低优先级非空值仍按既有优先级生效；遍历结束后仅记录到显式空字符串而最终无值时以 `[base.get] '<路径>': explicit empty string is not allowed` 中断。该开关当前只用于 integer 字段层的显式空值判断，不改变其他字段类型的空值语义。

## `base.field`

- 调用格式为 `list <key> <value> [渲染模板] [允许值列表]`；参数数量必须为 2 至 4，key 必须为非空字符串。渲染模板默认 `base.string`，也可使用当前 Chart 中真实存在且符合 value 类型的命名模板；`quote` 强制单行值双引号，`containers.env` 路由到容器环境变量专用处理。
- map/list 字段不得使用 `base.field (list <key> <父上下文> "<结构子模板>")` 直接委托；必须先调用结构子模板，使用 `fromYaml`/`fromYamlArray` 恢复并通过对应错误 helper 排除解析错误，再使用 `base.field (list <key> <恢复值> "base.map"/"base.slice")` 渲染。单一目标类型由 `base.map`/`base.slice` 执行最终类型门禁，调用方不得重复同类 `kindIs`。
- 指定允许值列表时，`base.field` 使用 `base.string` 渲染并在输出前校验枚举；允许值列表必须使用 Kubernetes 官方拼写并保持大小写敏感，不在列表中的值必须失败。用户输入不强制大小写敏感，调用方必须在传入前通过 `base.string.enum` 归一化为官方值。
- 渲染结果为空时不输出字段；map、list 和容器环境变量以换行缩进形式输出，多行字符串使用 `|-` 块标量，其他值使用单行键值对。
- `base.field` 只接收 key、已归一化 value 和渲染参数，不持有来源、缺失状态或可选性上下文，不推断字段是否生效；调用方须完成来源解析、错误保护和字段生效判断，只有字段生效时才调用。最终 `base.*` 渲染模板负责其目标类型门禁。缺失与 `null` 按被调用模板契约处理；`base.map`/`base.slice` 可将空集合渲染为 `{}`/`[]`，不得误认为通用渲染器会自动省略字段。
- 必填字段必须在调用 `base.field` 前完成存在性和按规格定义的非空校验，不得用默认值或空渲染掩盖缺失；单一目标类型交由最终 `base.*` 渲染模板校验，多类型输入仍须由调用方先完成分支选择。
- 不得引用不存在的 `base.int64`、`base.float64` 等渲染模板。数值渲染器必须以当前实际 `define` 和对应能力规格为准。
- `base.map` 与 `base.slice` 在渲染前对 deep copy 递归归一化整数值 float64，不修改调用方输入。

## YAML 标量归一化

- `base.scalar` 对 `base.get` 原始文本或等价 YAML 标量文本执行一次 YAML 标量解码，返回含 `kind` 与 `value` 的 map；string 保留字面值，bool 输出 `true`/`false`，整数输出十进制，整数值 float64 输出十进制整数；map、list 与非法标量中断。
- `base.bool` 接受原生 bool 或任意大小写 `true`/`false` 字符串；原生 bool 与字符串均归一化为小写 `true`/`false` 文本，其他类型或非法字符串以 `[base.bool]` 前缀中断；字符串首尾空白由 `base.scalar.bool` 先行 trim。
- `base.scalar.bool` 接受 raw string（不接受 list 参数），`null`、空字符串与仅空白字符串输出空字符串，其余输入经解码后交 `base.bool` 完成大小写不敏感归一化与校验。
- `base.scalar.bool` 对未设置值返回空字符串，对显式 `false` 返回非空字符串 `"false"`。调用方按 [取值与渲染](../rules/helm-templates.md#取值与渲染) 区分必填和可选字段，输出判断使用归一化结果。
- `base.scalar.int` 接受 raw string 或 `list [raw, allowQuoted]`，空值输出空字符串，其余输入经解码后交 `base.int`；`allowQuoted=false` 时带引号整数字符串保持中断。`base.int` 仅接受无符号十进制整数字符串。
- `base.signedInt` 接受 `int`、`int64`、无小数 `float64` 或去除首尾空白后匹配 `^[+-]?[0-9]+$` 的十进制整数字符串；字符串折叠前导零、去除 `+`、将 `-0`/`+0` 归一化为 `0`，并按 int64 闭区间 `[-9223372036854775808, 9223372036854775807]` 校验；返回十进制整数文本，小数、越界、空串、非数字与其他类型以 `[base.signedInt]` 前缀中断。
- `base.scalar.rollingUpdate` 接受 raw string，空值输出空字符串，其余输入经解码后交 `base.rollingUpdate`。
- `base.normalize.numbers` 接受 `dict "v" <value>` 并原地更新 `v`，递归把 map/slice 中的整数值 float64 归一化为 int64；不负责字段语义与渲染。
- 字符串字段优先使用 `base.string.normalize`；bool、int 与 IntOrString 字段使用对应 `base.scalar.*` 能力；Quantity、文件模式与端口等混合类型使用 `base.scalar` 的 `kind`/`value` 后交既有校验器。
- Quantity 字段通过 `base.quantity` 按类别分派：cpu 使用 `base.quantity.cpu`（非负整数或 `<integer>m`），memory 使用 `base.quantity.memory`（`<integer><unit>`），storage 使用 `base.quantity.storage`（复用内存格式），extended 使用 `base.quantity.extended`（非负整数），generic 使用 `base.quantity.generic`（按 Kubernetes 官方 Quantity 语法校验并保留原文本）；子能力仅由分派器或比较器调用，字段渲染通过 `base.quantity` + `base.rawString` 输出；`base.quantity.ge` 比较存储类 Quantity。
- Time 与 Duration 字段通过 `base.time` 校验并归一化：int、int64、整数 float64 与纯整数字符串按秒转换为 Go duration；Go duration 字符串与 RFC3339 时间戳原样返回；非法输入以 `[base.time]` 前缀中断。

## YAML 解析保护

- `fromYaml`/`fromYamlArray` 解析时必须分别使用 `base.isFromYamlError`/`base.isFromYamlArrayError` 检查解析错误。单一 map/list 目标类型排除错误后直接交给 `base.map`/`base.slice` 执行类型门禁，调用方不得重复 `kindIs`。
- `fromYamlArray` 对空输入返回空 list；array 目标类型应直接解析 `base.get` 输出，不得先用 `if` 判断原始字符串，也不得在成功后重复 `kindIs "slice"`。
- 无需 YAML 恢复的 string 通常直接交给选定的 `base.*` 渲染模板，不在调用方重复其类型校验。
- string、map、list 等多类型输入必须先排除解析错误，再使用 `kindIs` 按真实类型选择归一化分支；禁止以 `fromYaml` 是否返回非空作为类型判断。
- `fromYaml` 成功即保证结果是 map（`null`、`~`、`{}` 等标量或空输入解析为空 map），`fromYamlArray` 成功即保证结果是 list；对恢复结果再判断 `kindIs "map"` 或 `kindIs "slice"` 属于重复类型检查，不得写入。`kindIs` 只允许用于多类型输入的分支选择，或判断未经 YAML 恢复的原始元素（例如数组元素本身可能是 string 或 map）。

## Kubernetes 共用入口

- Kubernetes 资源和共享结构需要生成名称时使用 `base.name`。map 上下文按 `fullname` > `name` 取值；两者均缺失或为空时中断渲染，不得生成随机名或默认名。`name`、`rbac` 和 `apiservice` 模式分别执行对应格式及长度校验。
- Kubernetes 资源和共享结构需要生成标签时使用 `base.labels`。`justNameLabel=true` 时只输出 name 标签；否则合并自定义 `labels` 和可选 `helmLabels`，自定义标签优先于默认 Helm 标签，最终为空时补充 name 标签。`labels` 必须是 map，解析失败时中断；`helmLabels`、`justNameLabel` 接受 bool 或任意大小写字符串 `true`/`false`，空值与仅空白视为未设置，归一化为小写后按 `"true"` 判定启用，非法值由 `base.bool` 中断。
- `base.name` 和 `base.labels` 的用户可观察行为被变更触及时，必须先通过独立能力规格和 Helm 场景验证确认；静态实现说明不能替代当前规格。

## Kubernetes 字段引用扩展协议

`*FieldRefs` 是为 Kubernetes 字段来源扩展预留的协议族，其中 `*` 必须由具体能力的字段前缀替换。该协议用于统一 `<key>FileRefs` 与原生字段两类来源，不表示当前已经实现任意具体的 `*FieldRefs` 字段或同名命名模板。

- 来源统一为 `<key>FileRefs` 与原生字段两类，`<key>FileRefs` 作为低优先级来源向原生字段合并，原生字段优先；不再保留结构化字段层级。
- 合并按目标类型执行：map 递归合并且原生键优先；array 使用整体元素去重（原生条目在前），不使用 patch merge key；string 使用 coalesce。合并前必须校验类型，`null`、对象与非对象冲突和类型不一致必须中断。
- `<key>FileRefs.filePath` 必须是 Chart 内相对路径，并在读取前通过 `base.path` 的 `rel` 模式校验。`rel` 模式只排除绝对路径，实现还必须拒绝归一化结果为 `..` 或以 `../` 开头的 Chart 根目录逃逸路径。
- 容器级引用可以使用 `fieldPaths` 从文件内容按点分路径提取字段。
- 配置级引用不引入 `key` 语义；文件字段固定由 `fieldPaths` 或文件名派生路径提取。
- 实现具体 `*FieldRefs` 能力前，变更规格必须明确 `*` 对应的字段前缀、各来源的数据类型、生效条件与合并规则、文件格式、路径边界和关键失败场景。
- 未经变更规格、正式模板实现和 Helm 验证，不得在当前规格、values、Schema 或用户文档中宣称某个具体 `*FieldRefs` 能力已经可用。

## `base.fileRefs`

- 调用格式为 `dict`，包含 `files`、`fileRefs`、`native`、`type`、`owner`、`key`；`files` 为 Helm `.Files` 对象，在 `fileRefs` 非空时必填；`fileRefs` 与 `native` 为可空 string，`type` 为 `map`、`slice` 或 `string`。
- `fileRefs` 非空时委托 `base.fileRefs.read` 读取；缺失或空来源按 `type` 归一为 `{}`、`[]` 或空字符串。
- 读取、类型分派、递归校验与 map 合并由 `base.fileRefs.*` 承担；业务模板只调用 `base.fileRefs`。
- `map` 使用递归校验与 `mustMergeOverwrite`，原生键优先；`slice` 使用 `concat` 与 `mustUniq`，原生条目在前；`string` 先拦截 map 与 slice 结构，再由 `base.string.normalize` 解码并按 `coalesce` 取值。
- 类型不一致、map 对象与非对象冲突、任一层级 `null` 或参数非法时中断；合并结果为空时返回空内容。
- 失败消息：字段级使用 `[owner] key` 前缀并附带实际形态，参数错误使用 `[base.fileRefs]` 前缀；被委托模板失败保留其自身前缀。
