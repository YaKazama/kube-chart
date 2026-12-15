# RBAC 模板组设计

## 技术目标

- capability：`rbac`
- artifact-type：Helm library Chart 命名模板（4 个顶层资源模板、3 个 Definitions 结构模板、1 个 Old 结构模板）
- target：`rbac.clusterRole`（`templates/api-resources/Rbac/_ClusterRole.tpl`）、`rbac.clusterRoleBinding`（`templates/api-resources/Rbac/_ClusterRoleBinding.tpl`）、`rbac.role`（`templates/api-resources/Rbac/_Role.tpl`）、`rbac.roleBinding`（`templates/api-resources/Rbac/_RoleBinding.tpl`）、`definitions.aggregationRule`（`templates/api-resources/Definitions/_AggregationRule.tpl`）、`definitions.policyRule`（`templates/api-resources/Definitions/_PolicyRule.tpl`）、`definitions.roleRef`（`templates/api-resources/Definitions/_RoleRef.tpl`）、`old.subject`（`templates/api-resources/Old/_Subject.tpl`）

## 设计决策

### Decision: 顶层资源身份、字段顺序与 metadata

- requirements：`顶层 RBAC 资源固定头部与 metadata`、`rbac.clusterRole`、`rbac.role`、`rbac.clusterRoleBinding 与 rbac.roleBinding`
- choice：每个顶层模板在 define 内先将 `_rkind`、`_kind` 原地设为自身 Kind、移除用户数据中的 `_pkind`，随后以字面量最先输出 `apiVersion: "rbac.authorization.k8s.io/v1"` 与固定 `kind`；剩余字段按官方字段表顺序渲染：ClusterRole 为 `aggregationRule`、`metadata`、`rules`，ClusterRoleBinding 为 `metadata`、`roleRef`、`subjects`，Role 为 `metadata`、`rules`，RoleBinding 为 `metadata`、`roleRef`、`subjects`。`metadata` 以当前上下文委托 `definitions.objectMeta`，其输出经 `fromYaml` 恢复并以 `base.isFromYamlError` 排除解析错误后，校验非空且含 `name` 键，再以 `base.field` + `base.map` 输出。不输出 `status`、`---` 或其他资源。`rbac.clusterRole` 的 `aggregationRule` 为非空 map 时委托 `definitions.aggregationRule`，结果为空时不输出该字段；`rules` 逐项委托 `definitions.policyRule` 并去重去空。
- rationale：项目规则要求顶层资源模板在 define 内最先渲染固定头部，其后源码顺序与官方字段表顺序一致；字段顺序取自本地 `openspec/references/kubernetes-api-v1.36.html`。写入 `_rkind`、`_kind` 并移除 `_pkind` 是既有资源模板契约，可使 `definitions.objectMeta` 按 RBAC 身份选择名称模式与簇级 namespace 策略。

### Decision: 既有 metadata 与 labelSelector 复用边界

- requirements：`顶层 RBAC 资源固定头部与 metadata`、`definitions.aggregationRule`
- choice：`definitions.objectMeta` 与 `definitions.labelSelector` 均为 consume，不修改现有模板。`definitions.objectMeta` 已为 `ClusterRole`、`Role`、`ClusterRoleBinding`、`RoleBinding` 提供 rbac 名称模式，并在 namespace 排除列表包含 `ClusterRole`、`ClusterRoleBinding`；本 change 直接在顶层模板设置身份并透传。`definitions.labelSelector` 保持 `matchLabels` 必填语义；`definitions.aggregationRule` 仅对非空选择器 map 委托它，空选择器 map 由本层直接以空 map 输出 `{}`。
- rationale：draft 要求参考已有模板并遵守 openspec 约束；既有 `definitions.objectMeta` 能力已完全覆盖 RBAC 身份、名称与 cluster-scoped namespace 要求，无需改动共享模板。官方 LabelSelector 定义说明空选择器匹配所有对象，而现有 `definitions.labelSelector` 要求非空 `matchLabels`；修改该公共模板会波及其它资源且 draft 未授权 update，沿用既有 NetworkPolicy 与 PDB 的空选择器调用层短路模式。

### Decision: aggregationRule 选择器处理

- requirements：`definitions.aggregationRule`、`数组清洗与显式空字符串`
- choice：`definitions.aggregationRule` 以 `base.get` 读取 `clusterRoleSelectors` 后直接 `fromYamlArray`，以 `base.isFromYamlArrayError` 检查解析错误并中断；逐元素要求 `kindIs "map"`，空 map 直接作为渲染结果 `dict` 保留，非空 map 委托 `definitions.labelSelector`，其结果 `fromYaml` 并以 `base.isFromYamlError` 检查；收集结果以 `mustUniq` 去重；非空时以 `base.field` + `base.slice` 输出 `clusterRoleSelectors`，否则返回空内容。在 `rbac.clusterRole` 中，`aggregationRule` 为非空 map 时委托该模板，其输出恢复后为空时省略 `aggregationRule`。
- rationale：官方 LabelSelector 定义的空选择器匹配所有对象，因此 `{}` 是有效选择器不得按空值丢弃；父模板负责清洗与去重、子模板负责渲染，去重使用 Helm/Sprig 的 `mustUniq`。`definitions.labelSelector` 对非空输入恒输出非空 map 或在非法时中断，所以本层只需解析错误保护，不增加不可达的空内容分支；空选择器由本层直接保留为 `{}`，避免被误判为空结果丢弃。

### Decision: policyRule 字段与显式空字符串

- requirements：`definitions.policyRule`、`数组清洗与显式空字符串`
- choice：`definitions.policyRule` 按官方顺序逐字段读取 `apiGroups`、`nonResourceURLs`、`resourceNames`、`resources`、`verbs`；每个字段以 `base.get` 可选取值后直接 `fromYamlArray`，以 `base.isFromYamlArrayError` 排除解析错误，再逐元素要求 `kindIs "string"`。`apiGroups` 元素 `trim` 后保留空字符串并收集，随后 `mustUniq`；非空时以 `base.field` + `base.slice` 输出。其余四个字段元素 `trim` 后丢弃空字符串再 `mustUniq`；非空时以 `base.field` + `base.slice` 输出，否则省略。字段顺序固定为 `apiGroups`、`nonResourceURLs`、`resourceNames`、`resources`、`verbs`。
- rationale：官方说明 `apiGroups` 的 `""` 表示 core API group、`"*"` 表示所有 API group，因此 `""` 是有效显式值必须保留并显式渲染；`base.slice` 对 `[""]` 输出 `- ""`，`base.field` 只在渲染结果为空时省略字段，可保留该显式项。其他数组按 draft 要求用 Helm 函数去空去重。官方 HTML 未将任何 PolicyRule 字段标记为必填，且非资源 URL 规则合法地不含 `apiGroups`、`resources`，因此五字段均按可选处理，不虚构必填或默认值；不支持字符串简写。

### Decision: nonResourceURLs 约束

- requirements：`definitions.policyRule`
- choice：在字段清洗完成后，若 `nonResourceURLs` 非空而 `apiGroups`、`resourceNames`、`resources` 任一非空，则 `fail` 并以 `[definitions.policyRule] nonResourceURLs:` 指出字段；对 `nonResourceURLs` 每个元素，若含 `*`，仅当元素等于 `*` 或以 `/*` 结尾且此前不包含 `*` 时通过，否则 `fail` 并指出 `nonResourceURLs`。不检查该字段是否只用于 ClusterRoleBinding 引用的 ClusterRole。
- rationale：官方描述明确说明规则可应用于 API 资源或非资源 URL 路径但不可同时应用，且 `*` 仅允许作为路径的完整最终段；这些是当前输入可直接判定的约束。资源归属（ClusterRole 与引用方式）不在 PolicyRule 上下文内，列为非目标。

### Decision: roleRef 字段与必填

- requirements：`definitions.roleRef`
- choice：`definitions.roleRef` 按 `apiGroup`、`kind`、`name` 顺序渲染。`apiGroup` 以可选 `base.get` 读取，经 `base.string.normalize` 解码并 `trim`，非空时以 `quote` 输出，空时跳过且不补默认值、不校验格式。`kind` 与 `name` 以 `required=true` 读取，经 `base.string.normalize` 解码并 `trim`，空时 `fail` 并指出字段，非空时以 `quote` 输出。
- rationale：draft 已确认 roleRef 必填；参考既有引用结构 `definitions.typedLocalObjectReference` 与 `definitions.ingressClassParametersReference` 的既定模式，引用目标必需的 `kind` 与 `name` 必填，`apiGroup` 可选且不补默认值。官方 RoleRef 描述未定义 `apiGroup` 格式或 `kind` 枚举，不追加臆造校验。

### Decision: old.subject 归一化与组合校验

- requirements：`old.subject`
- choice：`old.subject` 按 `apiGroup`、`kind`、`name`、`namespace` 输出。`kind` 与 `name` 以 `required=true` 读取，其余可选；所有字段经 `base.string.normalize` 解码并 `trim`。`kind` 判空后经 `base.string.enum` 归一化为 `User`、`Group`、`ServiceAccount`；`name` 判空后通过；`apiGroup` 与 `namespace` 保持空串或 trim 后值。`ServiceAccount` 要求 `namespace` 非空，且 `apiGroup` 非空时 `fail`；`User`、`Group` 要求 `namespace` 为空，否则 `fail`。输出时先输出非空 `apiGroup`，再输出 `kind`、`name`，最后在 `ServiceAccount` 时输出 `namespace`；所有非空值以 `quote` 输出，不补默认 `apiGroup`。
- rationale：draft 已确认按官方说明校验：`kind` 大小写不敏感归一化且必须为官方三值、`name` 必填、组合约束与不补默认 `apiGroup`。官方 `Subject` 描述说明 `namespace` 对非命名空间类型（User/Group）非空时应报错，`ServiceAccount` 的 `apiGroup` 默认为空，因此拒绝非空值且不注入默认值；输出顺序取官方字段表。

### Decision: 绑定资源 roleRef 必填与 subjects 清洗

- requirements：`rbac.clusterRoleBinding 与 rbac.roleBinding`、`数组清洗与显式空字符串`
- choice：两个绑定模板分别以 `base.get` 的 `required=true` 读取 `roleRef`，直接 `fromYaml` 并以 `base.isFromYamlError` 检查类型错误，作为 map 委托 `definitions.roleRef`，其输出 `fromYaml` 并以解析错误保护后以 `base.field` + `base.map` 输出。`subjects` 以可选 `base.get` 读取后直接 `fromYamlArray` 并以 `base.isFromYamlArrayError` 检查；逐元素要求 `kindIs "map"`，委托 `old.subject`，结果 `fromYaml` 后检查解析错误并追加；最终 `mustUniq` 去重，非空时以 `base.field` + `base.slice` 输出，否则省略。
- rationale：draft 已确认 `roleRef` 必填、`subjects` 可选；`base.get` 必填模式拒绝缺失、null 与空 map，`fromYaml` 错误保护拒绝非 map；父模板负责回收结果与去重、子模板负责渲染，去重使用 Helm 函数。`old.subject` 成功时必含 `kind` 与 `name` 恒非空，故仅需解析错误保护，无需空结果分支。

### Decision: 规则投影与顶层直白写法

- requirements：`rbac.clusterRole`、`rbac.role`、`数组清洗与显式空字符串`
- choice：ClusterRole 与 Role 分别独立实现 `rules`：以可选 `base.get` 读取后直接 `fromYamlArray` 并检查解析错误，逐元素要求 `kindIs "map"`，委托 `definitions.policyRule`，结果 `fromYaml` 后检查解析错误，非空结果追加，最终 `mustUniq` 去重，非空时以 `base.field` + `base.slice` 输出，否则省略。不把这部分逻辑抽成共享辅助模板。
- rationale：draft 明确顶层模板固定为 4 个且禁止过度复用与抽象模板，要求直白写法；父模板回收子模板结果、丢弃无内容规则并按 Helm `mustUniq` 去重；子模板负责渲染。

### Decision: 顶层模板数量与禁止抽象复用

- requirements：`rbac.clusterRole`、`rbac.role`、`rbac.clusterRoleBinding 与 rbac.roleBinding`
- choice：本 change 只新增 4 个顶层资源 `define` 与 4 个结构/old `define`；顶层模板的规则、主体与身份逻辑在各文件内直接书写，不新增第 5 个顶层模板或额外公共/辅助命名模板；复用仅限于既有 `base.*`、`definitions.objectMeta`、`definitions.labelSelector` 与本 change 的 4 个被委托结构模板。
- rationale：draft 明确“顶层模板为 4 个，禁止过度复用及抽象模板”“直白写法”；工程规则禁止为单处调用抽取独立命名模板，也不得预留占位。

### Decision: 数组清洗与显式空字符串

- requirements：`数组清洗与显式空字符串`、`definitions.policyRule`、`definitions.aggregationRule`、`rbac.clusterRole`、`rbac.role`、`rbac.clusterRoleBinding 与 rbac.roleBinding`
- choice：各父模板在回收数组元素后使用 Helm/Sprig 的 `mustUniq` 按完全相等去重并保留首次出现顺序；string array 元素 `trim` 后丢弃空字符串，仅 `definitions.policyRule.apiGroups` 保留空字符串并去重；清洗后为空时省略对应字段。`base.slice` 渲染 `[""]` 输出 `- ""`，使显式空字符串可见。
- rationale：draft 明确去重去空由 Helm 函数处理，仅 `apiGroups` 的 `""` 为有效显式值需要保留；项目既有模式以父模板回收和清洗、子模板渲染为边界。

## 依赖契约

### Dependency: `base.get`

- availability：existing
- source：`templates/base/_get.tpl`
- operation：consume
- input：`list [上下文, 点分路径]` 或 `list [上下文, 点分路径, (dict "required" true)]`；使用默认别名识别；仅绑定模板的 `roleRef`、`definitions.roleRef.kind`、`definitions.roleRef.name`、`old.subject.kind`、`old.subject.name` 使用必填模式，其余为默认可选模式。
- output：YAML 字符串；可选路径全部缺失、`null` 或空字符串时为空输出；必填路径缺失、`null` 或按契约为空时中断。
- ownership：多源取值的优先级、别名识别、必填校验与 YAML 序列化由该模板负责；本层负责恢复结构、判空与字段渲染。

### Dependency: `base.field`

- availability：existing
- source：`templates/base/_field.tpl`
- operation：consume
- input：`list [key, value, 渲染模板]`；使用 `base.map`、`base.slice`、`quote`。
- output：单个 YAML 字段片段；渲染结果为空时不输出。
- ownership：缩进、块标量与引号输出由该模板负责；本层负责字段生效条件、字段顺序与类型/空值判断。

### Dependency: `base.map` / `base.slice`

- availability：existing
- source：`templates/base/_types.tpl`
- operation：consume
- input：map 或 slice，允许空集合；slice 含字符串项或 map 项。
- output：YAML 文本；空 map 输出 `{}`，空 slice 输出 `[]`，`[""]` 输出含 `- ""` 的列表；非目标类型中断。
- ownership：集合类型门禁与数值归一化由依赖层负责；本层负责恢复、清洗、去重与字段生效判断。

### Dependency: `base.string.normalize`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- input：`base.get` 返回的 YAML 标量文本。
- output：解码后的 string；空输入或 `null` 返回空字符串；非 string 标量中断。
- ownership：标量解码与引号剥离由依赖层负责；本层负责 `trim`、必填判空与组合校验。

### Dependency: `base.string.enum`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- input：`list [已 trim 的待归一化值, 允许值列表]`。
- output：允许值列表中的官方拼写；未命中时中断并给出合法范围。
- ownership：大小写不敏感归一化由依赖层负责；本层提供 `Subject.kind` 的允许值列表。

### Dependency: `base.isFromYamlError` / `base.isFromYamlArrayError`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- input：`fromYaml` / `fromYamlArray` 的返回值。
- output：`"true"` / `"false"`。
- ownership：识别 Helm 解析错误形态；本层在每次恢复后调用并决定失败信息。

### Dependency: `definitions.objectMeta`

- availability：existing
- source：`templates/api-resources/Definitions/_ObjectMeta.tpl`
- operation：consume
- input：已设置 `_rkind`、`_kind` 并移除 `_pkind` 的顶层资源上下文。
- output：可嵌入 `metadata` 下的 YAML 字段片段；名称、标签、注解与 namespace 规则由该模板收口；ClusterRole 与 ClusterRoleBinding 身份下不输出 namespace，RBAC 四种资源使用 rbac 名称模式。
- ownership：既有名称、标签、注解与 namespace 逻辑不变；本层只校验输出可解析、非空并包含 `name`。

### Dependency: `definitions.labelSelector`

- availability：existing
- source：`templates/api-resources/Definitions/_LabelSelector.tpl`
- operation：consume
- input：非空 LabelSelector map；保留 `matchLabels` 必填语义。
- output：`matchExpressions`、`matchLabels` 字段片段；`matchLabels` 缺失或为空时中断。
- ownership：选择器结构校验与枚举由该模板负责；本层仅在 `definitions.aggregationRule` 中跳过空 map 的委托并直接输出 `{}`。

### Dependency: `definitions.aggregationRule`

- availability：existing
- source：`templates/api-resources/Definitions/_AggregationRule.tpl`
- operation：add
- input：上下文 map，可包含可选 `clusterRoleSelectors`（LabelSelector array）。
- output：按 `clusterRoleSelectors` 输出的字段片段；空选择器 `{}` 保留，非空委托 `definitions.labelSelector`，去重后为空则返回空内容。
- ownership：本 change 新增该模板，负责选择器数组处理；LabelSelector 结构由 `definitions.labelSelector` 收口。

### Dependency: `definitions.policyRule`

- availability：existing
- source：`templates/api-resources/Definitions/_PolicyRule.tpl`
- operation：add
- input：上下文 map，可包含五个可选 string array 字段 `apiGroups`、`nonResourceURLs`、`resourceNames`、`resources`、`verbs`。
- output：按官方顺序输出的 PolicyRule 字段片段；`apiGroups` 保留显式 `""` 并去重，其余字段去空去重；类型非法或 `nonResourceURLs` 冲突时中断；无有效内容时返回空内容。
- ownership：本 change 新增该模板，负责字段顺序、数组清洗、显式空串保留与 `nonResourceURLs` 约束。

### Dependency: `definitions.roleRef`

- availability：existing
- source：`templates/api-resources/Definitions/_RoleRef.tpl`
- operation：add
- input：上下文 map，可包含 `apiGroup`（可选）、`kind`（必填）、`name`（必填）。
- output：按 `apiGroup`、`kind`、`name` 顺序输出的字段片段；`kind` 与 `name` 缺失或为空时中断；`apiGroup` 为空时省略且不补默认值。
- ownership：本 change 新增该模板，负责 RoleRef 字段读取、必填判断与渲染。

### Dependency: `old.subject`

- availability：existing
- source：`templates/api-resources/Old/_Subject.tpl`
- operation：add
- input：上下文 map，包含必填 `kind`、`name` 及可选 `apiGroup`、`namespace`。
- output：按 `apiGroup`、`kind`、`name`、`namespace` 顺序输出的 Subject 字段片段；`kind` 归一化为 `User`、`Group`、`ServiceAccount`，组合非法时中断。
- ownership：本 change 新增该模板，负责 kind 枚举归一化、必填判空、组合校验与渲染。

## 代码边界

### `templates/api-resources/Rbac/_ClusterRole.tpl`

- access：write
- operations：新增 `define "rbac.clusterRole"`，渲染 `ClusterRole`。
- writable-scopes：新增文件中的整体契约注释、字段注释、`define "rbac.clusterRole"` 及其字段处理。

### `templates/api-resources/Rbac/_ClusterRoleBinding.tpl`

- access：write
- operations：新增 `define "rbac.clusterRoleBinding"`，渲染 `ClusterRoleBinding`。
- writable-scopes：新增文件中的整体契约注释、字段注释、`define "rbac.clusterRoleBinding"` 及其字段处理。

### `templates/api-resources/Rbac/_Role.tpl`

- access：write
- operations：新增 `define "rbac.role"`，渲染 `Role`。
- writable-scopes：新增文件中的整体契约注释、字段注释、`define "rbac.role"` 及其字段处理。

### `templates/api-resources/Rbac/_RoleBinding.tpl`

- access：write
- operations：新增 `define "rbac.roleBinding"`，渲染 `RoleBinding`。
- writable-scopes：新增文件中的整体契约注释、字段注释、`define "rbac.roleBinding"` 及其字段处理。

### `templates/api-resources/Definitions/_AggregationRule.tpl`

- access：write
- operations：新增 `define "definitions.aggregationRule"`。
- writable-scopes：新增文件中的整体契约注释、字段注释、`define "definitions.aggregationRule"` 及其处理。

### `templates/api-resources/Definitions/_PolicyRule.tpl`

- access：write
- operations：新增 `define "definitions.policyRule"`。
- writable-scopes：新增文件中的整体契约注释、字段注释、`define "definitions.policyRule"` 及其处理。

### `templates/api-resources/Definitions/_RoleRef.tpl`

- access：write
- operations：新增 `define "definitions.roleRef"`。
- writable-scopes：新增文件中的整体契约注释、字段注释、`define "definitions.roleRef"` 及其处理。

### `templates/api-resources/Old/_Subject.tpl`

- access：write
- operations：新增 `define "old.subject"`。
- writable-scopes：新增文件中的整体契约注释、字段注释、`define "old.subject"` 及其处理。

### `templates/api-resources/Definitions/_ObjectMeta.tpl`

- access：read
- operations：只读取并调用既有 `definitions.objectMeta`。

### `templates/api-resources/Definitions/_LabelSelector.tpl`

- access：read
- operations：只读取并调用既有 `definitions.labelSelector`。

### `templates/base/_get.tpl`

- access：read
- operations：调用 `base.get` 读取字段与必填取值。

### `templates/base/_field.tpl`

- access：read
- operations：调用 `base.field` 输出 metadata、roleRef、rules、subjects、aggregationRule 与各字段。

### `templates/base/_types.tpl`

- access：read
- operations：调用 `base.map` 与 `base.slice` 作为字段渲染模板。

### `templates/base/_convert.tpl`

- access：read
- operations：调用 `base.string.normalize`、`base.string.enum`、`base.isFromYamlError` 与 `base.isFromYamlArrayError`。

## 验证设计

- 最小有效输入：在 `/tmp/sd-kube-chart/` 最小 application Chart 中以 `file://` 加载本 Chart，分别渲染 4 个顶层模板的最小合法输入，验证固定 `apiVersion`、`kind` 位于首位、`metadata` 非空、无 `status` 与 `---`，ClusterRole 与 ClusterRoleBinding 不输出 `namespace`，Role 与 RoleBinding 沿用既有 `metadata.namespace` 行为。
- 较完整有效输入：渲染含 `aggregationRule`、metadata 标签/注解与多条 `rules` 的 ClusterRole/Role，以及含 `roleRef` 与多种 `subjects` 的 ClusterRoleBinding/RoleBinding，验证官方字段顺序、`old.subject` 字段顺序、`kind` 大小写归一化、`apiGroup`/`namespace` 组合与输出、重复项去重、无内容规则移除与可选字段省略。
- `aggregationRule` 与 `labelSelector` 边界：验证空选择器 `{}` 保留、非空选择器委托真实 `definitions.labelSelector`、重复选择器去重、缺失或空 `clusterRoleSelectors` 返回空内容，以及 `matchLabels` 缺失时沿用既有 `definitions.labelSelector` 失败。
- `policyRule` 显式字符串与清洗：分别验证资源规则五字段官方顺序与非资源规则 `nonResourceURLs`、`verbs` 顺序，`apiGroups` 显式 `""` 保留并去重、其余数组去掉空字符串并去重、空数组省略与全空返回空内容；验证 `nonResourceURLs` 与 `apiGroups`/`resources`/`resourceNames` 互斥，合法通配符 `/healthz/*` 与 `*` 成功，非法位置 `/api/*/pods` 与 `/api*` 中断。
- 关键失败场景：metadata 缺少名称、`aggregationRule`/`rules`/`subjects` 非数组、数组元素非 map、`roleRef` 缺失/`null`/空 map/非 map、`roleRef` 的 `kind`/`name` 缺失、`old.subject` 的 `kind` 非法或缺失、`name` 缺失、ServiceAccount 缺少 `namespace` 或带非空 `apiGroup`、User/Group 带非空 `namespace`、subject 与 roleRef 字段非 string、policyRule 字段非数组或元素非 string，均断言 `helm template` 非零退出；模板自身产生的失败断言消息包含对应字段名，委托能力产生的失败保留其自身前缀。
- 真实依赖与 fixture 边界：最小 Chart 只包含调用模板与 values，通过 `file://` 使用本 Chart 真实的 `base.*`、`definitions.*`、`old.*` 模板，不复制或替换被验证模板；上述渲染验证仅为最小 Chart 的轻量验证，不等同于 `helm lint .` 或完整发布检查。
