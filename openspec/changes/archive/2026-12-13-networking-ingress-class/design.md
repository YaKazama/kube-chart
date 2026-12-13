# networking.ingressClass 设计

## 技术目标

- capability：`networking.ingressClass`
- artifact-type：`Helm 命名模板`
- target：`templates/api-resources/Networking/_IngressClass.tpl`，`define "networking.ingressClass"`

## 设计决策

### Decision: 顶层资源头部与上下文身份

- requirements：`渲染 networking.k8s.io/v1 IngressClass`
- choice：在 `define "networking.ingressClass"` 内先将 `_rkind`、`_kind` 写为 `IngressClass` 并移除用户数据中的 `_pkind`（身份控制键不进入输出），随后按 `apiVersion`、`kind`、`metadata`、`spec` 顺序渲染；头部使用字面量 `apiVersion: "networking.k8s.io/v1"` 与 `kind: "IngressClass"`；`metadata` 以同一上下文委托 `definitions.objectMeta`，`spec` 以同一上下文委托 `networking.ingressClassSpec`，两者均用 `fromYaml` 恢复、以 `base.isFromYamlError` 排除解析错误、空输出时中断；`metadata` 额外用 `hasKey` 确认恢复结果含 `name` 键，再以 `base.field` + `base.map` 渲染。
- rationale：顶层资源模板必须固定输出 `apiVersion`/`kind` 并写入身份控制键；字段顺序取自本地 API 镜像 `openspec/references/kubernetes-api-v1.36.html` 中 IngressClass 的字段表；`metadata` 的 `namespace` 省略由 `definitions.objectMeta` 按 `IngressClass` 身份处理，本层不做 `omit`，与 `networking.ipAddress` 一致。

### Decision: IngressClassSpec 的 controller 与 parameters 形态分派

- requirements：`渲染 IngressClassSpec`
- choice：`controller` 以 `base.get` 的 `required=true` 与 `allowEmpty=false` 读取，经 `base.string.normalize` 解码并 `trim` 后判空，非空时以 `base.field` + `quote` 渲染；`parameters` 以 `base.get` 的 `allowEmpty=false` 读取后 `trim`，空输出时不输出字段；否则用 `fromYaml` 恢复：返回解析错误时进入字符串分支，无解析错误时进入对象分支且空对象中断；两分支统一得到 map 后委托 `definitions.ingressClassParametersReference`，字段级校验由该模板完成，其输出以 `fromYaml` 恢复、排除解析错误与空输出后以 `base.field` + `base.map` 渲染。
- rationale：`parameters` 是规格声明的多类型字段，必须先排除解析错误再选择分支；Helm 的 `fromYaml` 仅接受 map 文档，标量、布尔、数字与序列一律返回错误 map，因此解析错误即非对象形态的唯一判据，随后由抽象字符串归一化或字段校验决定失败。`controller` 使用 `allowEmpty=false` 拒绝显式空串，`required=true` 拒绝缺失，与 `networking.ingressSpec` 的字符串字段约定一致；规格未要求格式与长度校验，因此不追加。

### Decision: parameters 抽象字符串拆分与位置消歧

- requirements：`parameters 抽象字符串归一化`
- choice：从 `base.env` 读取既有 `SPLIT.SPACE_COMMA`（`\s*[,\s]+\s*`），对 `base.string.normalize` 解码后的文本执行 `mustRegexSplit`，再用 `mustWithout` 去除首尾空段；段数为 2 至 5 之外时 `fail`。第 3 段以 `lower` 后是否属于 `cluster`、`namespace` 判断形态：属于时写入 `scope`，第 4 段写入 `namespace`，存在第 5 段则 `fail`；不属于时第 3 段写入 `apiGroup`，第 4 段写入 `scope`，第 5 段写入 `namespace`。仅把非空字段写入归一化 dict；`scope` 合法性由 `definitions.ingressClassParametersReference` 的 `base.string.enum` 收口。
- rationale：规格已锁定逗号与空白等价，`SPLIT.SPACE_COMMA` 正是项目内该语义的集中常量，无需新增表达式；位置消歧必须在父模板完成，才能把单一 map 边界交给下游。`base.string.enum` 已提供大小写不敏感归一化，父模板只用 `lower` 做形态判定，不复制枚举值校验逻辑。

### Decision: definitions.ingressClassParametersReference 字段渲染与互斥校验

- requirements：`渲染 IngressClassParametersReference`
- choice：按 `apiGroup`、`kind`、`name`、`namespace`、`scope` 的官方输出顺序处理；`apiGroup`、`kind`、`name` 逐字段以 `base.get` 取值，`apiGroup` 使用 `allowEmpty=false`，`kind`、`name` 使用 `required=true` 与 `allowEmpty=false`，经 `base.string.normalize` 解码并 `trim`；`kind`、`name` 为空时 `fail`，`apiGroup` 为空时跳过；随后以 `allowEmpty=false` 提前读取 `scope` 原值（仅用于互斥校验，不立即渲染），经 `base.string.enum` 归一化为 `Cluster` 或 `Namespace`；再以 `allowEmpty=false` 读取 `namespace`，经 `base.string.normalize` 解码并 `trim`，按 `scope` 执行必填或禁止规则，非空时以 `base.field` + `quote` 渲染；最后在官方位置渲染 `scope`。
- rationale：`base.string.normalize` 已对非字符串标量中断，无需额外 `kindIs`；`allowEmpty=false` 把显式空串按未命中处理并在无其他来源时中断，正好对应“显式空串失败、缺失或 null 视为未设置”。`namespace` 与 `scope` 的互斥是跨字段约束，`scope` 必须在渲染 `namespace` 前取值，其输出位置仍保持官方顺序。

### Decision: definitions.objectMeta 的 IngressClass 身份

- requirements：`definitions.objectMeta 对 IngressClass 的 namespace 处理`
- choice：在 `define "definitions.objectMeta"` 的 namespace 排除列表中增加 `IngressClass`，与既有集群级资源同列；同步更新整体契约注释中的排除范围说明。名称模式保持默认，不新增分支。
- rationale：`IngressClass` 是集群级资源，既有列表已按有效资源身份排除集群级对象的 `namespace`，扩展同一列表即可；挂载在已存在的集中判断上，不复制 namespace 取值逻辑。

## 依赖契约

### Dependency: `definitions.objectMeta`

- availability：existing
- source：`templates/api-resources/Definitions/_ObjectMeta.tpl`
- operation：update
- input：可写 map 上下文，含 metadata 字段与 `_kind`、`_rkind` 控制键。
- output：metadata YAML map；无有效内容时为空输出；`IngressClass` 身份下不输出 `namespace`。
- ownership：`definitions.objectMeta` 负责名称模式选择、标签、注解与 namespace 分支；本 change 只新增 `IngressClass` 的 namespace 排除。

### Dependency: `networking.ingressClassSpec`

- availability：existing
- source：`templates/api-resources/Networking/_IngressClassSpec.tpl`
- operation：add
- input：可写 map 上下文，含 `controller` 与可选 `parameters`。
- output：按 `controller`、`parameters` 顺序输出的 YAML 字段片段；成功时至少包含 `controller`。
- ownership：本模板负责取值、形态分派、抽象字符串归一化、委托 `definitions.ingressClassParametersReference` 与字段渲染。

### Dependency: `definitions.ingressClassParametersReference`

- availability：existing
- source：`templates/api-resources/Definitions/_IngressClassParametersReference.tpl`
- operation：add
- input：归一化后的 map，含可选 `apiGroup`、必填 `kind`、必填 `name`、可选 `namespace`、可选 `scope`。
- output：按 `apiGroup`、`kind`、`name`、`namespace`、`scope` 顺序输出的 YAML 字段片段；成功时至少包含 `kind` 与 `name`。
- ownership：本模板负责五个字段的解码、必填判断、`scope` 归一化、`namespace` 互斥校验与渲染；调用方负责形态分派与 map 构造。

### Dependency: `base.get`

- availability：existing
- source：`templates/base/_get.tpl`
- operation：consume
- input：`list [上下文, 点分路径, (dict 选项)]`；必填字段使用 `required=true`，可选字段使用默认 `required=false`，需要拒绝显式空串时传 `allowEmpty=false`。
- output：YAML 字符串；可选路径缺失时为空输出；必填路径缺失或按契约不允许的空值时中断。
- ownership：`base.get` 负责多数据源取值、合并、类型转换与必填校验；本层负责字段语义、形态分派、互斥校验与渲染。

### Dependency: `base.field`

- availability：existing
- source：`templates/base/_field.tpl`
- operation：consume
- input：`list [key, value, 渲染模板]`；`metadata`、`spec`、`parameters` 使用 `base.map`，字符串字段使用 `quote`。
- output：YAML 键值片段；值为空时不输出；map 使用换行缩进。
- ownership：`base.field` 负责单个键值渲染；本层负责取值、结构恢复、空值与生效判断。

### Dependency: `base.string.normalize`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- input：YAML 标量文本字符串。
- output：解码后的 string；空输入或 null 返回空字符串；非法标量或非 string 中断。
- ownership：`base.string.normalize` 只负责标量解码；本层负责 `trim`、分段、枚举归一化与格式校验。

### Dependency: `base.string.enum`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- input：`list [待归一化值, 允许值列表]`；`scope` 使用 `list "Cluster" "Namespace"`。
- output：允许值列表中的官方拼写；未命中或参数非法时中断。
- ownership：`base.string.enum` 负责大小写不敏感匹配与官方拼写返回；本层负责 `trim` 与调用时机。

### Dependency: `base.isFromYamlError`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- input：任意 `fromYaml` 返回值。
- output：布尔字符串；仅识别 map 且含 `Error` 键。
- ownership：`base.isFromYamlError` 负责识别 Helm `fromYaml` 错误形态；本层负责失败消息与形态分派。

### Dependency: `base.map`

- availability：existing
- source：`templates/base/_types.tpl`
- operation：consume
- input：map。
- output：序列化 YAML 字符串；非 map 中断。
- ownership：`base.map` 负责 map 类型门禁与序列化；本层负责 YAML 恢复与空输出判断。

### Dependency: `base.env`

- availability：existing
- source：`templates/base/_env.tpl`
- operation：consume
- input：`""`；经 `fromYaml` 恢复常量 map。
- output：常量 map；读取既有键 `SPLIT.SPACE_COMMA`。
- ownership：`base.env` 负责集中常量结构与类型；本层只读取目标键并传给 `mustRegexSplit`，不内联或复制表达式。

## 代码边界

### `templates/api-resources/Networking/_IngressClass.tpl`

- access：write
- operations：新增 `define "networking.ingressClass"`。
- writable-scopes：新文件中的 `define "networking.ingressClass"` 及其字段处理。

### `templates/api-resources/Networking/_IngressClassSpec.tpl`

- access：write
- operations：新增 `define "networking.ingressClassSpec"`。
- writable-scopes：新文件中的 `define "networking.ingressClassSpec"` 及其字段处理。

### `templates/api-resources/Definitions/_IngressClassParametersReference.tpl`

- access：write
- operations：新增 `define "definitions.ingressClassParametersReference"`。
- writable-scopes：新文件中的 `define "definitions.ingressClassParametersReference"` 及其字段处理。

### `templates/api-resources/Definitions/_ObjectMeta.tpl`

- access：write
- operations：在 namespace 排除列表中新增 `IngressClass`，并同步更新整体契约注释中的排除范围说明。
- writable-scopes：`define "definitions.objectMeta"` 内 namespace 排除条件与该模板整体契约注释；不修改名称模式分支及其他资源身份行为。

### `templates/base/_get.tpl`

- access：read
- operations：`consume base.get` 的取值、必填、`allowEmpty` 与返回边界。

### `templates/base/_field.tpl`

- access：read
- operations：`consume base.field` 的键值渲染与 `base.map`/`quote` 分派契约。

### `templates/base/_convert.tpl`

- access：read
- operations：`consume base.string.normalize`、`base.string.enum` 与 `base.isFromYamlError` 契约。

### `templates/base/_types.tpl`

- access：read
- operations：`consume base.map` 的序列化与类型门禁契约。

### `templates/base/_env.tpl`

- access：read
- operations：`consume base.env` 的常量结构并读取 `SPLIT.SPACE_COMMA`。

## 验证设计

- 最小有效输入：`networking.ingressClass` 传入合法 `name` 与 `controller`，验证固定头部、字段顺序、`metadata` 无 `namespace`、无 `status`。
- 较完整有效输入：`metadata` 带 `labels` 与 `annotations`，`parameters` 使用完整五段抽象字符串（`name`、`kind`、`apiGroup`、`scope: Namespace`、`namespace`），验证字段顺序与规范化结果。
- `parameters` 抽象字符串边界：2 段、3 段 scope、3 段 apiGroup、4 段 scope 与 namespace、4 段 apiGroup 与 scope、5 段、逗号/空格/混合分隔符、首尾空白。
- `parameters` 关键失败：1 段、6 段、第 3 段为 scope 且存在第 5 段、空字符串、纯空白、空对象、数字、布尔、数组。
- `definitions.ingressClassParametersReference` 互斥与失败：`scope` 为 `Namespace` 缺少 `namespace`、`scope` 为 `Cluster` 或缺失却提供 `namespace`、显式空字符串、`scope` 非法值、非字符串标量、必填缺失、未知键忽略。
- `definitions.objectMeta` 的 `IngressClass` 身份：验证输入含 `namespace` 时输出无 `namespace`，并回归其他资源身份的 `namespace` 行为。
- 所有场景在 `/tmp/sd-kube-chart/` 新建的最小 application Chart 中执行 `helm template`，加载当前 change 变更的真实模板与真实依赖；不使用同名 fixture 替代被修改的 `definitions.objectMeta`。
