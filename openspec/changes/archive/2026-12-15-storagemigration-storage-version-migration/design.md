# storagemigration.storageVersionMigration 设计

## 技术目标

- capability：`storagemigration.storageVersionMigration`
  - artifact-type：Helm 命名模板（资源模板）
  - target：`templates/api-resources/Storagemigration/_StorageVersionMigration.tpl`
- capability：`storagemigration.storageVersionMigrationSpec`
  - artifact-type：Helm 命名模板（资源结构模板）
  - target：`templates/api-resources/Storagemigration/_StorageVersionMigrationSpec.tpl`
- capability：`definitions.groupResource`
  - artifact-type：Helm 命名模板（共享结构模板）
  - target：`templates/api-resources/Definitions/_GroupResource.tpl`
- capability：`definitions.objectMeta`
  - artifact-type：Helm 命名模板（共享结构模板更新）
  - target：`templates/api-resources/Definitions/_ObjectMeta.tpl`

## 设计决策

### Decision: StorageVersionMigration 顶层字段闭环

- requirements：`StorageVersionMigration 顶层资源渲染`
- choice：`storagemigration.storageVersionMigration` 在 `define` 块内原地设置 `_kind` 与 `_rkind` 为 `StorageVersionMigration` 并移除 `_pkind`，固定输出 `apiVersion: "storagemigration.k8s.io/v1beta1"` 与 `kind: "StorageVersionMigration"`；随后按字段顺序处理 `metadata` 与 `spec`。`metadata` 以当前上下文委托 `definitions.objectMeta`，检查返回 YAML 解析错误与非空结果，不额外检查 `name`，通过后以 `base.field` 配 `base.map` 输出。`spec` 以当前上下文委托 `storagemigration.storageVersionMigrationSpec`，检查返回 YAML 解析错误；结果非空时以 `base.field` 配 `base.map` 输出，空结果省略。输入中的 `status` 不读取、不校验、不输出。
- rationale：满足顶层资源的固定身份、字段顺序、必填与非必填边界，并沿用既有集群级资源的 metadata 与可选 spec 处理模式；允许 `generateName` 通过避免额外行为。

### Decision: StorageVersionMigrationSpec resource 归一化

- requirements：`StorageVersionMigration spec 的 resource 归一化`
- choice：`storagemigration.storageVersionMigrationSpec` 经 `base.get` 读取 `resource` 并 trim，空输出时直接返回空内容。非空输出先 `fromYaml`：解析成功且结果为 map 时视为原生 map，空 map 中断，非空 map 直接委托 `definitions.groupResource`；解析失败或结果不是 map 时按 string 简化处理，先用 `base.string.normalize` 解码并 trim，结果为空返回空内容，否则用 `base.env` 的 `SPLIT.SPACE_COMMA` 经 `mustRegexSplit` 拆分且不去空不去重，段数不是 2 时中断；逐段 trim 后，空段仅接受 `""` 或 `''` 并转换为空字符串，非空段包含单引号或双引号时中断，其余作为裸 token 使用。第 1 段作为 `resource`、第 2 段作为 `group` 构造 map 委托 `definitions.groupResource`。委托结果检查解析错误与空内容，非空时以 `base.field` 配 `base.map` 输出 `resource` 字段。其他非 map 非 string 类型由解析或 `base.string.normalize` 中断。
- rationale：满足资源简写固定两段、空格或逗号分隔、空段引号占位与非空段裸 token 的规则；直接使用现有 `SPLIT.SPACE_COMMA` 且不调用会去重去空的清洗能力，避免相同两段被去重导致误判；空 map 与缺失/空字符串由非空原始输出与 `fromYaml` 结果区分。

### Decision: GroupResource 字段闭环与显式空值处理

- requirements：`GroupResource 字段解析与渲染`
- choice：`definitions.groupResource` 按 `group`、`resource` 顺序逐字段处理。每个字段先以 `or (and (hasKey . "<field>") (ne (kindOf (get . "<field>")) "invalid")) (and (hasKey . "<field>Alias") (ne (kindOf (get . "<field>Alias")) "invalid"))` 判断直接上下文是否存在且非 `null` 的规范键或同级别名，并将取反结果作为 `required` 选项传给 `base.get`；`base.get` 负责四层来源、别名优先级与必填缺失中断。读取到原始文本后经 `base.string.normalize` 解码并 trim；原始文本非空时以 `quote` 加 `base.rawString` 经 `base.field` 输出双引号标量；原始文本为空且 `required=false`（直接上下文提供非 `null` 空值）时输出 `""`。非 string 标量由 `base.string.normalize` 中断；不校验名称格式或枚举。
- rationale：复用 `base.get` 的四层来源、别名优先级与 `required` 必填校验，显式空字符串不阻止低优先级非空值；仅当 `base.get` 无取值时再以直接上下文非 `null` 键存在性区分显式空值与缺失/`null`，避免改写 `base.get`。

### Decision: objectMeta namespace 排除

- requirements：`ObjectMeta 对 StorageVersionMigration 省略 namespace`
- choice：在 `definitions.objectMeta` 现有 namespace 排除条件中加入 `StorageVersionMigration`，并同步该模板契约注释中的排除清单；其他资源身份与字段逻辑保持不变。
- rationale：draft 明确要求修改共享模板排除列表，资源为集群级且顶层模板已设置 `_kind`/`_rkind` 并移除 `_pkind`。

## 依赖契约

### Dependency: `base.get`

- availability：existing
- source：`templates/base/_get.tpl`
- operation：consume
- input：`list [上下文 map, 点分路径 string, (dict "required" <bool>)]`
- output：可被 `fromYaml`/`fromYamlArray` 解析的 YAML 文本；`required=false` 时缺失、`null` 或显式空字符串返回空输出；`required=true` 时缺失或空值中断
- ownership：`base.get` 负责四层来源、别名识别、取值与 `required` 必填校验；本层负责 `required` 取值策略、解析、归一化与空值渲染

### Dependency: `base.field`

- availability：existing
- source：`templates/base/_field.tpl`
- operation：consume
- input：`list [字段名, 值, 渲染模板]`
- output：字段 YAML 片段；渲染结果为空时不输出
- ownership：`base.field` 负责字段输出格式；本层负责值处理与生效判断

### Dependency: `base.map`

- availability：existing
- source：`templates/base/_types.tpl`
- operation：consume
- input：map 值
- output：YAML map 字符串；非 map 中断
- ownership：`base.map` 负责 map 类型门禁与序列化；本层负责提供已渲染 map

### Dependency: `base.rawString`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- input：string
- output：原样 string；非 string 中断
- ownership：`base.rawString` 负责保留已 `quote` 的双引号文本；本层负责 `quote` 与空值判断

### Dependency: `base.string.normalize`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- input：`base.get` 返回的 YAML 标量文本或等价标量文本
- output：解码后的 string 或空字符串；非 string 或非法标量中断
- ownership：`base.string.normalize` 负责 YAML 标量解码；本层负责 trim、默认空值处理与格式校验

### Dependency: `base.isFromYamlError`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- input：`fromYaml` 返回值
- output：布尔字符串 `"true"` 或 `"false"`
- ownership：`base.isFromYamlError` 负责识别解析错误形态；本层负责错误文案与分支判定

### Dependency: `base.env`

- availability：existing
- source：`templates/base/_env.tpl`
- operation：consume
- input：空字符串占位
- output：可由 `fromYaml` 恢复的常量 map；本层读取 `SPLIT.SPACE_COMMA`
- ownership：`base.env` 负责集中常量定义；本层不新增或内联同义正则

### Dependency: `definitions.objectMeta`

- availability：existing
- source：`templates/api-resources/Definitions/_ObjectMeta.tpl`
- operation：update
- input：含 `_kind`/`_rkind` 及 ObjectMeta 字段的 map 上下文
- output：metadata 下字段 YAML 片段；`StorageVersionMigration` 身份下不包含 `namespace`；解析错误或非法名称/标签中断
- ownership：本 change 仅更新 namespace 排除清单及契约注释以加入 `StorageVersionMigration`，其余 metadata 行为由该模板继续负责

### Dependency: `definitions.groupResource`

- availability：unavailable
- source：无
- operation：add
- input：仅含 `group`、`resource` 及相关别名的 map 上下文
- output：按顺序输出 `group`、`resource` 字段片段；直接上下文非 `null` 空值输出 `""`；缺失、`null` 或低优先级空字符串在无直接上下文键时中断，非 string 中断
- ownership：复核确认当前缺失，本 change 以 add 新增该定义模板，负责四层取值、别名优先级、空值渲染与必填校验

### Dependency: `storagemigration.storageVersionMigrationSpec`

- availability：unavailable
- source：无
- operation：add
- input：可包含 `resource` 的上下文 map
- output：非空时输出 `resource` 字段片段，空值返回空内容；空 map、非法类型或简写格式错误中断
- ownership：复核确认当前缺失，本 change 以 add 新增该模板，负责资源 map/string 分支、简写解析与 `definitions.groupResource` 委托

## 代码边界

### `templates/api-resources/Definitions/_ObjectMeta.tpl`

- access：write
- operations：update `definitions.objectMeta` 的 namespace 排除清单与对应契约注释
- writable-scopes：namespace 排除条件中的资源身份列表及契约注释中的 namespace 排除清单描述；仅新增 `StorageVersionMigration` 条目

### `templates/api-resources/Definitions/_GroupResource.tpl`

- access：write
- operations：add `definitions.groupResource`
- writable-scopes：新文件的契约注释与 `definitions.groupResource` define 全部内容

### `templates/api-resources/Storagemigration/_StorageVersionMigrationSpec.tpl`

- access：write
- operations：add `storagemigration.storageVersionMigrationSpec`
- writable-scopes：新文件的契约注释与 `storagemigration.storageVersionMigrationSpec` define 全部内容

### `templates/api-resources/Storagemigration/_StorageVersionMigration.tpl`

- access：write
- operations：add `storagemigration.storageVersionMigration`
- writable-scopes：新文件的契约注释与 `storagemigration.storageVersionMigration` define 全部内容

## 验证设计

- `/tmp/sd-kube-chart/` 新建最小 application Chart，加载本次新增模板与真实既有依赖（`base/*`、`definitions/_ObjectMeta.tpl`），执行最小有效输入：`storageVersionMigration` 仅含 `metadata.name` 与原生 `resource` map（`group`、`resource`），验证固定 `apiVersion`/`kind`、metadata 输出、`spec.resource` 字段及不输出 `status`；验证直接上下文 `group`/`resource` 常规渲染。
- 同一隔离 Chart 执行较完整有效输入：`storageVersionMigration` 含 `status`、`namespace`、`labels`、`annotations`、`generateName`（仅 generateName 且 labels 非空）以及多种 `resource` 简写（空格、逗号、混用、首尾空白、`""`/`''` 空段与两段均为空段）；验证 `status` 忽略、StorageVersionMigration metadata 不输出 `namespace`、允许 generateName；验证 `definitions.groupResource` 的 `.Values`/`.Context` 优先级、同源别名优先级、空别名回退、显式空字符串不阻止低优先级回退、直接上下文空值/空白值/空别名渲染 `""`、低优先级空白值渲染 `""`。
- 同一隔离 Chart 执行关键失败输入：`resource` 空 map `{}`、数字/列表/布尔等非 map 非 string 类型、1 段或 3 段简写、未加引号空段（`pods,`、`,apps`）、非空段带引号（`"pods" apps`、`"pods apps"`）；`definitions.groupResource` 缺失/null/非 string 字段、直接上下文无键时的低优先级空字符串；顶层 metadata 缺少有效输入或 `definitions.objectMeta` 返回错误；预期均中断渲染。
- 真实依赖与 fixture 边界：上述场景使用真实既有 `base/*` 与 `definitions.objectMeta`，只证明本次新增模板、共享定义更新与顶层模板在隔离最小 Chart 中的调用和分支行为，不替代完整 Chart 发布检查。
