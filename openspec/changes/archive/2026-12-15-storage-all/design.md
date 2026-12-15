# 存储类资源模板设计

## 技术目标

- capability：`storage.storageClass`
  - artifact-type：Helm 命名模板（资源模板）
  - target：`templates/api-resources/Storage/_StorageClass.tpl`
- capability：`storage.volumeAttributesClass`
  - artifact-type：Helm 命名模板（资源模板）
  - target：`templates/api-resources/Storage/_VolumeAttributesClass.tpl`
- capability：`definitions.topologySelectorTerm`
  - artifact-type：Helm 命名模板（共享结构模板）
  - target：`templates/api-resources/Definitions/_TopologySelectorTerm.tpl`
- capability：`definitions.topologySelectorLabelRequirement`
  - artifact-type：Helm 命名模板（共享结构模板）
  - target：`templates/api-resources/Definitions/_TopologySelectorLabelRequirement.tpl`
- capability：`definitions.objectMeta`
  - artifact-type：Helm 命名模板（共享结构模板更新）
  - target：`templates/api-resources/Definitions/_ObjectMeta.tpl`

## 设计决策

### Decision: StorageClass 字段闭环

- requirements：`StorageClass 资源渲染`
- choice：在 `storage.storageClass` 中先写入 `_kind`、`_rkind` 为 `StorageClass` 并移除 `_pkind`，固定输出 `apiVersion: "storage.k8s.io/v1"`、`kind: "StorageClass"`，随后按 `allowVolumeExpansion`、`allowedTopologies`、`metadata`、`mountOptions`、`parameters`、`provisioner`、`reclaimPolicy`、`volumeBindingMode` 顺序逐字段完成取值、归一化、校验和 `base.field` 渲染。`allowVolumeExpansion` 先经 `base.scalar` 识别空白字符串并跳过，其余输入交 `base.scalar.bool` 后由 `base.bool` 门禁；`provisioner` 使用必填取值、`base.string.normalize` 与 trim；`reclaimPolicy`、`volumeBindingMode` 使用 `base.string.normalize`、trim 与 `base.string.enum` 归一化为官方枚举；`mountOptions` 只解析为 string array，逐项校验 string、trim、去空并去重；`parameters` 解析为 map 后逐项校验键值为 string，空 map 不输出；`metadata` 委托 `definitions.objectMeta` 并校验 YAML 解析错误与非空结果。
- rationale：符合 `StorageClass 资源渲染` 对固定身份、字段顺序、必填/可选、枚举与失败边界的要求，并复用既有取值、归一化与渲染能力。

### Decision: StorageClass allowedTopologies 混用解析

- requirements：`StorageClass allowedTopologies 输入`
- choice：`allowedTopologies` 经 `base.get` 取值后直接由 `fromYamlArray` 恢复并检查解析错误，不预判原始字符串空值。逐条目处理：字符串条目 trim 后为空则跳过，非空时使用 `base.slice.cleanup` 与已有常量 `base.env` 的 `SPLIT.SPACE_COMMA` 切分并去空去重，少于 2 段时中断，第 1 段作为 `key`、其余段作为 `values`，构造仅含一个 requirement 的 `matchLabelExpressions` map 并委托 `definitions.topologySelectorTerm`；对象条目直接委托 `definitions.topologySelectorTerm`；其他类型中断。子模板返回 YAML 解析错误时中断，返回空结果时丢弃，非空结果收集后按完整结构去重；最终列表为空时不输出该字段，否则通过 `base.slice` 输出。
- rationale：条目级识别同时满足原生数组、字符串数组与混用；空格/逗号切分复用现有 `base.env` 常量，不新增正则；持有 `allowedTopologies` 的模板统一完成数组去重去空。

### Decision: VolumeAttributesClass 字段与 parameters 限制

- requirements：`VolumeAttributesClass 资源渲染`
- choice：在 `storage.volumeAttributesClass` 中先写入 `_kind`、`_rkind` 为 `VolumeAttributesClass` 并移除 `_pkind`，固定输出 `apiVersion: "storage.k8s.io/v1"`、`kind: "VolumeAttributesClass"`，按 `driverName`、`metadata`、`parameters` 顺序渲染。`driverName` 必填取值、`base.string.normalize` 解码并 trim，空值中断，不校验驱动名格式；`metadata` 委托 `definitions.objectMeta` 并校验 YAML 解析错误与非空结果；`parameters` 必填取值后经 `fromYaml` 恢复并检查解析错误，逐项校验键 trim 后非空且键值均为 string（值允许空字符串），条目数不超过 512，遍历累计 `len(key)` 与 `len(value)` 的 UTF-8 字节长度不超过 262144，通过后以 `base.map` 输出。
- rationale：满足 `VolumeAttributesClass 资源渲染` 的必填、键约束、值与大小上限要求；`len` 对 Go string 返回 UTF-8 字节长度。

### Decision: TopologySelectorLabelRequirement 字段渲染

- requirements：`TopologySelectorLabelRequirement 渲染`
- choice：`definitions.topologySelectorLabelRequirement` 只接受 map 上下文，不解析字符串简写。`key` 通过 `base.get` 必填取值、`base.string.normalize` 解码、trim 后判空，再委托 `base.labelKey` 校验标签键语法，最终以带引号标量输出；`values` 通过 `base.get` 必填取值、`fromYamlArray` 恢复并检查解析错误，逐元素要求 string、trim、跳过空项、去重，清理后为空时中断，非空时以 `base.slice` 输出；不校验标签值语法。
- rationale：满足 `TopologySelectorLabelRequirement 渲染` 的 map 上下文、必填与非空清洗边界，复用现有标签键校验能力。

### Decision: TopologySelectorTerm 清洗与委托

- requirements：`TopologySelectorTerm 渲染`
- choice：`definitions.topologySelectorTerm` 只接受 map 上下文。`matchLabelExpressions` 经 `base.get`、`fromYamlArray` 恢复并检查解析错误；逐条目处理：`null` 与空对象按空项移除；非空对象委托 `definitions.topologySelectorLabelRequirement` 并检查返回 YAML 解析错误，非空结果追加；其他类型中断。结果经 `mustCompact` 与 `mustUniq` 清洗后非空时以 `base.slice` 输出，空时返回空内容。
- rationale：满足 `TopologySelectorTerm 渲染` 的静默空结果、条目清理、去重与失败边界；结构模板不重复父级类型门禁。

### Decision: objectMeta namespace 排除

- requirements：`集群级资源 metadata 不渲染 namespace`
- choice：在 `definitions.objectMeta` 现有 namespace 排除条件中加入 `StorageClass` 与 `VolumeAttributesClass`，并同步该模板契约注释中的排除清单；其他资源身份与字段逻辑保持不变。
- rationale：两项资源均为集群级且 draft 明确要求 `definitions.objectMeta` 对其不渲染 namespace，现有资源模板已设置 `_kind`/`_rkind` 并移除 `_pkind`。

## 依赖契约

### Dependency: `base.get`

- availability：existing
- source：`templates/base/_get.tpl`
- operation：consume
- input：`list [上下文 map, 点分路径 string, 可选选项 dict]`
- output：可被 `fromYaml`/`fromYamlArray` 解析的 YAML 文本；缺失时为空文本，必填缺失或类型非法时按 `base.get` 契约中断
- ownership：`base.get` 负责多层取值、别名识别与必填校验；本层负责字段后续解析、归一化与失败边界

### Dependency: `base.field`

- availability：existing
- source：`templates/base/_field.tpl`
- operation：consume
- input：`list [字段名, 值, 渲染模板或 quote, 可选允许值列表]`
- output：字段 YAML 片段，空渲染结果不输出，非法渲染模板或枚举值中断
- ownership：`base.field` 负责统一字段输出、引号与枚举校验；本层负责取值、解析与生效判断

### Dependency: `base.scalar`

- availability：existing
- source：`templates/base/_scalar.tpl`
- operation：consume
- input：`base.get` 返回的 YAML 标量文本 string
- output：含 `kind` 与 `value` 的 YAML map；非法标量中断
- ownership：`base.scalar` 负责标量解码与类型分类；本层仅用于识别空白字符串分支

### Dependency: `base.scalar.bool`

- availability：existing
- source：`templates/base/_scalar.tpl`
- operation：consume
- input：`base.get` 返回的 YAML 标量文本 string
- output：`true`/`false` 文本或空字符串；非法输入中断
- ownership：`base.scalar.bool` 负责布尔解码与 `base.bool` 门禁；本层负责空白跳过与字段输出

### Dependency: `base.string.normalize`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- input：`base.get` 返回的 YAML 标量文本 string
- output：解码后的 string 或空字符串；非 string 或因解析失败中断
- ownership：`base.string.normalize` 负责 YAML 标量解码；本层负责 trim、判空与格式/枚举校验

### Dependency: `base.string.enum`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- input：`list [待归一化 string, 非空 string 允许值列表]`
- output：官方大小写拼写的 string；未命中或参数非法中断
- ownership：`base.string.enum` 负责大小写不敏感枚举归一化；本层提供允许值列表并交由 `base.field` 校验

### Dependency: `base.isFromYamlError`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- input：`fromYaml` 返回值
- output：布尔字符串 `"true"` 或 `"false"`
- ownership：`base.isFromYamlError` 负责识别 YAML 解析错误形态；本层负责错误文案与中断

### Dependency: `base.isFromYamlArrayError`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- input：`fromYamlArray` 返回值
- output：布尔字符串 `"true"` 或 `"false"`
- ownership：`base.isFromYamlArrayError` 负责识别数组解析错误形态；本层负责错误文案与中断

### Dependency: `base.env`

- availability：existing
- source：`templates/base/_env.tpl`
- operation：consume
- input：空字符串占位
- output：可由 `fromYaml` 恢复的常量 map；本层仅读取 `SPLIT.SPACE_COMMA`
- ownership：`base.env` 负责集中常量定义；本层不新增或内联同义正则

### Dependency: `base.slice.cleanup`

- availability：existing
- source：`templates/base/_collection.tpl`
- operation：consume
- input：`list [待清洗值, 拆分正则]`（`allowedTopologies` 字符串条目使用 `SPLIT.SPACE_COMMA`）
- output：可由 `fromYamlArray` 恢复的 YAML 列表；拆分、trim、去空与去重后输出
- ownership：`base.slice.cleanup` 负责字符串切分与列表清洗；本层负责段数校验、键值语义与 term 构造

### Dependency: `base.labelKey`

- availability：existing
- source：`templates/base/_k8s.tpl`
- operation：consume
- input：`list [标签键 string, 调用方模板名, 调用方字段路径]`
- output：trim 后通过标签键语法校验的 string；非法参数或语法中断
- ownership：`base.labelKey` 负责 Kubernetes 标签键语法校验；本层负责必填判空与渲染

### Dependency: `definitions.objectMeta`

- availability：existing
- source：`templates/api-resources/Definitions/_ObjectMeta.tpl`
- operation：update
- input：含 `_kind`/`_rkind` 及 ObjectMeta 字段的 map 上下文
- output：metadata 下字段 YAML 片段；StorageClass 与 VolumeAttributesClass 身份下不包含 `namespace`；解析错误或无效名称中断
- ownership：本 change 仅更新 namespace 排除清单以加入 `StorageClass` 与 `VolumeAttributesClass`，其余注解、标签、名称与校验行为由该模板继续负责

### Dependency: `definitions.topologySelectorLabelRequirement`

- availability：unavailable
- source：无
- operation：add
- input：仅含 TopologySelectorLabelRequirement 字段的 map 上下文
- output：`key`、`values` YAML 字段片段；必填缺失、类型非法、key 语法非法或 values 清洗后为空时中断
- ownership：复核确认当前缺失，本 change 以 add 新增该定义模板，负责字段必填、key 标签键语法与 values 清洗；父模板负责传入已归一化 map

### Dependency: `definitions.topologySelectorTerm`

- availability：unavailable
- source：无
- operation：add
- input：仅含 TopologySelectorTerm 字段的 map 上下文
- output：非空时输出 `matchLabelExpressions` 字段片段，无有效 requirement 时返回空内容；类型非法或 requirement 非法时中断
- ownership：复核确认当前缺失，本 change 以 add 新增该定义模板，负责任务内的条目清洗、去重与 requirement 委托；父模板负责传入已归一化 map

## 代码边界

### `templates/api-resources/Definitions/_TopologySelectorLabelRequirement.tpl`

- access：write
- operations：add `definitions.topologySelectorLabelRequirement`
- writable-scopes：新文件的契约注释与 `definitions.topologySelectorLabelRequirement` define 全部内容

### `templates/api-resources/Definitions/_TopologySelectorTerm.tpl`

- access：write
- operations：add `definitions.topologySelectorTerm`
- writable-scopes：新文件的契约注释与 `definitions.topologySelectorTerm` define 全部内容

### `templates/api-resources/Definitions/_ObjectMeta.tpl`

- access：write
- operations：update `definitions.objectMeta` 的 namespace 排除清单与对应契约注释
- writable-scopes：namespace 排除条件中 `StorageClass`、`VolumeAttributesClass` 两项及契约注释中的排除清单描述

### `templates/api-resources/Storage/_StorageClass.tpl`

- access：write
- operations：add `storage.storageClass`
- writable-scopes：新文件的契约注释与 `storage.storageClass` define 全部内容

### `templates/api-resources/Storage/_VolumeAttributesClass.tpl`

- access：write
- operations：add `storage.volumeAttributesClass`
- writable-scopes：新文件的契约注释与 `storage.volumeAttributesClass` define 全部内容

## 验证设计

- `/tmp/sd-kube-chart/` 最小 application Chart 加载本次变更模板与必要既有依赖（`base/*`、`definitions/_ObjectMeta.tpl`），执行最小有效输入：`storage.storageClass` 仅含 metadata.name 与 provisioner、`storage.volumeAttributesClass` 含 metadata.name、driverName 与一项 parameters，验证固定 apiVersion/kind、最小字段集与两资源 metadata 均无 namespace；`definitions.topologySelectorLabelRequirement` 与 `definitions.topologySelectorTerm` 最小有效结构正确。
- 同一隔离 Chart 执行较完整有效输入：StorageClass 含 `allowVolumeExpansion: false`、混用字符串与原生对象的 `allowedTopologies`（含空格/逗号分隔、重复与空项）、缺失/`null`/空数组或仅空条目的 `allowedTopologies` 不输出、大小写混合枚举、`mountOptions`（含重复、空白与首尾空白）、`parameters`、labels/annotations；VolumeAttributesClass 含多组参数及空字符串值；验证字段顺序、官方枚举拼写、`allowVolumeExpansion: false` 输出、allowedTopologies 解析、去重与空集合省略、mountOptions 清洗、parameters 类型与空值输出；验证 topology term 对 `null`/空对象/重复 requirement 的清洗与空 term 返回空输出。
- 同一隔离 Chart 执行关键失败输入：StorageClass 缺失/空白 provisioner、非布尔 allowVolumeExpansion、非法条目类型、缺少 values 的字符串条目、非法枚举、非数组或非字符串元素的 mountOptions、非对象或非字符串值的 parameters；VolumeAttributesClass 缺失/空白 driverName、缺失/空 parameters、空键或空白键、非字符串键值、513 个参数、累计 262145 字节参数；`definitions.topologySelectorLabelRequirement` 缺失/空白/非法 key、缺失/空/非数组/非字符串元素的 values、仅空白的 values；`definitions.topologySelectorTerm` 非数组 matchLabelExpressions 与非对象条目，预期均中断渲染。
- 真实依赖与 fixture 边界：上述验证只证明本次新增模板与对 `definitions.objectMeta` 的 namespace 排除在隔离最小 Chart 中的调用和分支行为，不替代完整 Chart 发布检查。
