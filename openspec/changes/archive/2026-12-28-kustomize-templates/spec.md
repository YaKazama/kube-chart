---
updated_at: "2026-12-27T17:59:10Z"
---

# Kustomize 模板与完整示例规格

## Purpose

`kustomize.kustomization` 把用户提供的 values 映射渲染为单个 `kustomize.config.k8s.io/v1beta1` `Kustomization` YAML 文档，覆盖官方参考页及其全部子项字段、主页面列出的 `generators`/`transformers`/`validators`，以及 `metadata`、`helmGlobals`、`configurations` 等相关结构；只做取值投影与字段级校验，不解释文件内容或模拟 kustomize 运行期语义。

## ADDED Requirements

### Requirement: 固定资源身份与字段顺序

系统 MUST 输出单个固定 `apiVersion: "kustomize.config.k8s.io/v1beta1"`、`kind: "Kustomization"` 的 YAML 文档，字段平铺顶层且无 `spec` 包装；输入中的 `apiVersion`、`kind` MUST 被忽略，未定义的顶层字段 MUST 静默忽略；可选字段缺失、空字符串或空集合时 MUST 省略；所有字段缺失时 MUST 仍输出只含 `apiVersion` 与 `kind` 的文档；输出 MUST 不包含 `status`。

输出字段 MUST 按以下固定顺序出现：`metadata`、`openapi`、`namePrefix`、`nameSuffix`、`namespace`、`commonLabels`、`labels`、`commonAnnotations`、`patchesStrategicMerge`、`patchesJson6902`、`patches`、`images`、`replacements`、`replicas`、`vars`、`sortOptions`、`resources`、`components`、`crds`、`bases`、`configMapGenerator`、`secretGenerator`、`helmGlobals`、`helmCharts`、`generatorOptions`、`configurations`、`generators`、`transformers`、`validators`、`buildMetadata`。

#### Scenario: 最小输入

- **WHEN** 仅提供 `namePrefix`、`namespace` 与 `resources`
- **THEN** 输出固定 `apiVersion`、`kind` 以及按固定顺序排列的这三个字段，不输出任何空字段

#### Scenario: 空输入

- **WHEN** 上下文不包含任何可识别字段
- **THEN** 输出仅包含 `apiVersion` 与 `kind` 的最小文档，不中断渲染

#### Scenario: 未知字段与输入身份键忽略

- **WHEN** 输入包含 `apiVersion`、`kind`、`status` 或未在规格中定义的顶层键
- **THEN** 输出使用固定 `apiVersion`/`kind`，上述输入键不进入输出

#### Scenario: 完整输入的输出顺序

- **WHEN** 输入同时包含规格支持的全部顶层字段
- **THEN** 输出字段按固定顺序出现，且只包含输入中实际提供的字段

### Requirement: 元数据与映射字段

`metadata` MUST 接受可选对象，只识别 `name`、`namespace`、`labels`、`annotations`；`name` MUST NOT 要求必填，MUST NOT 注入 Helm 标签或其他默认字段。`labels`、`annotations` 以及 `commonLabels`、`commonAnnotations` MUST 是 string 到 string 的映射，非映射或值不是字符串时 MUST 中断。`openapi` MUST 为可选对象且只在 `path` 与 `version` 中二选一且非空：空对象 MUST 视为未设置并省略；非空对象 MUST 在 `path` 与 `version` 中提供且仅提供一个非空值，两者同时设置或均未提供非空值（含仅含未知键）时 MUST 中断，其他键 MUST 忽略，且 MUST NOT 校验 `version` 是否为 kustomize 内置版本。`namePrefix`、`nameSuffix`、`namespace` MUST 接受可被 YAML 标量解码为字符串的值；空字符串或仅空白 MUST 视为未设置并省略，非字符串标量或集合 MUST 中断。

#### Scenario: 元数据与映射渲染

- **WHEN** 提供 `metadata.name`、`metadata.labels`、`commonLabels`、`commonAnnotations` 与 `namespace`
- **THEN** 输出对应 `metadata` 对象及顶层映射字段，空对象字段省略

#### Scenario: openapi 二选一

- **WHEN** `openapi` 仅提供非空 `path` 或仅提供非空 `version`
- **THEN** 输出对应单个 `openapi` 键值

#### Scenario: openapi 冲突或缺失

- **WHEN** 非空 `openapi` 对象同时设置非空 `path` 与 `version`，或 `path`/`version` 均为空字符串或缺失（含仅包含未知键）
- **THEN** 中断渲染并给出字段原因

#### Scenario: 非字符串映射值与标量失败

- **WHEN** `commonLabels`、`commonAnnotations`、`metadata.labels` 或 `metadata.annotations` 的值不是字符串，或 `namePrefix` 等标量字段不是字符串
- **THEN** 中断渲染并给出字段原因

### Requirement: 标签字段

`labels` MUST 为可选数组，元素 MUST 是非空对象；元素支持 `pairs`（string 映射）、`includeSelectors`、`includeTemplates`、`includeVolumeClaimTemplates`（boolean）与 `fields`（`FieldSpec` 数组）。`FieldSpec` 支持可选字符串 `group`、`version`、`kind`、`path` 与可选 boolean `create`。空数组 MUST 省略；非数组、非对象元素或空对象元素 MUST 中断。

#### Scenario: label 含 fields 渲染

- **WHEN** `labels` 元素包含 `pairs`、`includeSelectors`、`includeTemplates`、`includeVolumeClaimTemplates` 与非空 `fields`
- **THEN** 输出对应 `labels` 数组及逐项 `fields` 字段

#### Scenario: 空数组省略

- **WHEN** `labels` 为空数组或缺失
- **THEN** 不输出 `labels` 字段

#### Scenario: 非法元素失败

- **WHEN** `labels` 元素为 `{}`、非对象、`pairs` 非映射或 `fields` 元素非对象
- **THEN** 中断渲染并给出对应下标与字段原因

### Requirement: 字符串列表字段

顶层字符串列表字段 `patchesStrategicMerge`、`resources`、`components`、`crds`、`bases`、`configurations`、`generators`、`transformers`、`validators` 以及嵌套结构中的字符串列表字段（`legacySortOptions.orderFirst`/`orderLast`、`kvPairSources.literals`/`files`/`envs`、`helmChart.additionalValuesFiles`/`apiVersions`、`replacementTarget.fieldPaths`）MUST 接受可选数组；每个元素 MUST 是 YAML 解码后的非空字符串，仅空白或非字符串元素 MUST 中断；顺序 MUST 保留，空数组 MUST 省略，非数组 MUST 中断。字段内容 MUST 按不透明字符串输出，不检查路径、URL、文件存在性，不解析 `patchesStrategicMerge`、`generators`、`transformers`、`validators` 中的内联 KRM 内容。

#### Scenario: 多行内联补丁字符串保留

- **WHEN** `patchesStrategicMerge` 或 `generators` 的元素为多行字符串
- **THEN** 输出保留原始多行内容

#### Scenario: 空数组省略

- **WHEN** 字符串列表字段为空数组或缺失
- **THEN** 不输出该字段

#### Scenario: 空白或非字符串元素失败

- **WHEN** 字符串列表元素为仅空白字符串、数字、布尔或对象
- **THEN** 中断渲染并给出对应下标原因

### Requirement: 补丁字段

`patches` 与 `patchesJson6902` MUST 为可选数组，元素 MUST 是非空 `Patch` 对象；每项 MUST 在 `path` 与 `patch` 中严格二选一且为非空字符串，`target` 可选 `Selector`，`options` 可选 `PatchOptions`。`patchesJson6902` 每项 MUST 提供非空 `target` 对象且 `target.name` MUST 非空。`Selector` 支持可选字符串 `group`、`version`、`kind`、`name`、`namespace`、`labelSelector`、`annotationSelector`；`PatchOptions` 支持可选 boolean `allowNameChange`、`allowKindChange`。`Patch.patch` 多行文本 MUST 保留为块标量。

#### Scenario: path 补丁渲染

- **WHEN** `patches` 元素提供 `path`、`target` 与 `options`
- **THEN** 输出包含完整 `target` 与 `options` 的补丁对象

#### Scenario: 内联 JSON6902 补丁渲染

- **WHEN** `patches` 元素提供多行 `patch` 字符串与 `target`
- **THEN** 输出 `patch` 为块标量的补丁对象

#### Scenario: path 与 patch 互斥

- **WHEN** `patches` 或 `patchesJson6902` 元素同时设置 `path` 与 `patch`，或两者都未设置
- **THEN** 中断渲染并给出对应字段原因

#### Scenario: patchesJson6902 缺少 target 或 name

- **WHEN** `patchesJson6902` 元素缺少 `target`、`target` 为空对象或缺少非空 `name`
- **THEN** 中断渲染并给出对应下标与字段原因

### Requirement: 镜像字段

`images` MUST 为可选数组，元素 MUST 是非空对象；`name` MUST 必填且非空；`newName`、`newTag`、`digest`、`tagSuffix` 中至少一个 MUST 非空。所有镜像字符串 MUST 保持字符串语义，可被 YAML 解释为数字或布尔的取值 MUST 以引号输出。空数组 MUST 省略；缺失 `name`、无任何变更字段或元素非对象 MUST 中断。

#### Scenario: tag 与 digest 渲染

- **WHEN** `images` 提供 `name` 与 `newTag`、`digest` 或 `tagSuffix`
- **THEN** 输出保持字符串语义的对应字段，如 `newTag: "1.27"`

#### Scenario: 缺失必填或无变更字段

- **WHEN** `images` 元素缺失 `name`，或 `newName`/`newTag`/`digest`/`tagSuffix` 均为空
- **THEN** 中断渲染并给出对应下标与字段原因

### Requirement: 替换字段

`replacements` MUST 为可选数组，元素 MUST 是非空对象；每项 MUST 满足 `path` 与内联配置互斥：`path` 非空时 MUST NOT 同时设置 `source`、`sourceValue` 或 `targets`；内联时 MUST 在 `source` 与 `sourceValue` 中严格二选一且非空，`targets` MUST 为非空数组。`source` MUST 为非空对象，支持可选字符串 `group`、`version`、`kind`、`name`、`namespace`、`fieldPath` 与可选 `options`；`sourceValue` MUST 为非空字符串。每个 target MUST 提供非空 `select` 对象，`reject` 可选非空 `Selector` 数组，`fieldPaths` 可选非空字符串数组，`options` 可选。`FieldOptions` 支持可选非空字符串 `delimiter` 与 `encoding`、可选有符号整数 `index`（允许负数，显式 `0` 输出）与可选 boolean `create`。空数组 MUST 省略。

#### Scenario: path 形式替换渲染

- **WHEN** `replacements` 元素仅提供非空 `path`
- **THEN** 输出单个 `path` 字段对象

#### Scenario: 内联 sourceValue 与负 index 渲染

- **WHEN** `replacements` 元素提供 `sourceValue`、`targets[].select`、`fieldPaths` 与 `options.index: -1`
- **THEN** 输出包含 `sourceValue`、target 与 `index: -1` 的对象

#### Scenario: 互斥与缺失失败

- **WHEN** 元素同时设置 `path` 与 `source`/`sourceValue`/`targets`，或内联时同时设置 `source` 与 `sourceValue`，或两者均缺失，或 `targets` 为空，或 target 缺少 `select`
- **THEN** 中断渲染并给出对应字段原因

#### Scenario: 非法 index 失败

- **WHEN** `options.index` 为小数、非数字字符串或其他非整数类型
- **THEN** 中断渲染并给出字段原因

### Requirement: 副本字段

`replicas` MUST 为可选数组，元素 MUST 是非空对象；`name` MUST 必填且非空；`count` MUST 必填且为非负整数（接受 `int`/`int64`、整数值 `float64` 或纯整数字符串）；显式 `0` MUST 输出；负数、小数、非数字字符串或其他类型 MUST 中断。

#### Scenario: 0 与正数渲染

- **WHEN** `replicas` 元素提供 `name` 与 `count: 0` 或正整数
- **THEN** 输出对应整数值

#### Scenario: 负或非整数失败

- **WHEN** `replicas[].count` 为负数、小数或非整数文本
- **THEN** 中断渲染并给出字段原因

### Requirement: 变量字段

`vars` MUST 为可选数组，元素 MUST 是非空对象；`name` MUST 必填且非空；`objref` MUST 必填且为非空对象，其中 `name` MUST 必填且非空，`apiVersion`、`group`、`version`、`kind`、`namespace` 为可选字符串；`fieldref` 可选对象。`fieldref` MUST 兼容 `fieldPath` 与 `fieldpath` 两种拼写：`fieldPath` 优先，仅在 `fieldPath` 缺失或为空时读取 `fieldpath`；两者均非空且值不同 MUST 中断；输出键 MUST 统一为 `fieldPath`；两者均为空或仅含未知键时 MUST 省略 `fieldref`。

#### Scenario: 规范 fieldPath 输出

- **WHEN** `vars[].fieldref` 提供 `fieldPath`
- **THEN** 输出 `fieldref.fieldPath` 字段

#### Scenario: fieldpath 兼容归一

- **WHEN** `vars[].fieldref` 仅提供 `fieldpath`
- **THEN** 输出归一化为 `fieldref.fieldPath`

#### Scenario: fieldPath 与 fieldpath 冲突

- **WHEN** `vars[].fieldref` 同时提供非空 `fieldPath` 与 `fieldpath` 且值不同
- **THEN** 中断渲染并给出字段原因

#### Scenario: 缺少 name 或 objref

- **WHEN** `vars` 元素缺少 `name`、`objref` 或 `objref.name`
- **THEN** 中断渲染并给出对应字段原因

### Requirement: 排序选项字段

`sortOptions` MUST 为可选对象，支持可选枚举 `order`（合法值 `legacy`、`fifo`，大小写不敏感归一化为官方拼写）与可选对象 `legacySortOptions`（支持可选非空字符串数组 `orderFirst`、`orderLast`）。空对象 MUST 省略；`order` 为 `fifo` 时 MUST NOT 丢弃 `legacySortOptions`；非法 `order` MUST 中断。

#### Scenario: legacy 排序与自定义列表

- **WHEN** `sortOptions` 提供 `order: legacy` 与 `legacySortOptions.orderFirst`/`orderLast`
- **THEN** 输出完整 `sortOptions` 对象并保留列表顺序

#### Scenario: 枚举大小写归一

- **WHEN** `sortOptions.order` 为 `FIFO` 或 `Legacy`
- **THEN** 输出归一化为 `fifo` 或 `legacy`

#### Scenario: 非法 order

- **WHEN** `sortOptions.order` 不在合法集合内
- **THEN** 中断渲染并给出合法值范围

### Requirement: 生成器字段

`generatorOptions` MUST 为可选对象，支持 string 映射 `labels`、`annotations` 与可选 boolean `disableNameSuffixHash`、`immutable`。`configMapGenerator` 与 `secretGenerator` MUST 为可选数组，元素 MUST 是非空对象；`name` MUST 必填且非空；`namespace` 可选字符串；`behavior` 可选枚举 `create`、`replace`、`merge`（大小写不敏感归一化）；`literals`、`files`、`envs` 为可选非空字符串数组；`env` 为可选非空字符串；`options` 可选 `generatorOptions`；`secretGenerator` 额外支持可选非空字符串 `type`（不限制具体取值）。KV 字段 MUST 按不透明字符串输出，不校验 `key=value`、`key=path` 或文件存在性。

#### Scenario: ConfigMap 与 Secret 生成器渲染

- **WHEN** `configMapGenerator` 与 `secretGenerator` 元素提供 `name`、KV 字段、`options`，且 secret 提供 `type`
- **THEN** 输出对应生成器数组与逐项 `options` 字段

#### Scenario: behavior 归一化

- **WHEN** `behavior` 为 `Merge`、`CREATE` 或 `replace`
- **THEN** 输出归一化为 `merge`、`create` 或 `replace`

#### Scenario: 缺失 name 或非法 behavior

- **WHEN** 生成器元素缺少 `name`，或 `behavior` 不在合法集合内
- **THEN** 中断渲染并给出对应字段原因

### Requirement: Helm 字段

`helmGlobals` MUST 为可选对象，支持可选非空字符串 `chartHome`、`configHome`。`helmCharts` MUST 为可选数组，元素 MUST 是非空对象；`name` MUST 必填且非空；`repo`、`version`、`releaseName`、`namespace`、`valuesFile`、`nameTemplate`、`kubeVersion` 为可选字符串；`additionalValuesFiles`、`apiVersions` 为可选非空字符串数组；`valuesInline` 为可选任意值映射（值不限定字符串）；`valuesMerge` 为可选枚举 `merge`、`override`、`replace`（大小写不敏感归一化）；`includeCRDs`、`skipHooks`、`skipTests`、`debug`、`devel` 为可选 boolean。空数组 MUST 省略。

#### Scenario: 完整 Helm 图表字段渲染

- **WHEN** `helmCharts` 元素提供 `name`、版本、release、values 相关字段与 boolean 字段
- **THEN** 输出完整 `helmCharts` 对象，`valuesInline` 保留任意值类型

#### Scenario: 缺失 name 或非法 valuesMerge

- **WHEN** `helmCharts` 元素缺少 `name`，或 `valuesMerge` 不在合法集合内
- **THEN** 中断渲染并给出对应字段原因

### Requirement: 构建元数据字段

`buildMetadata` MUST 为可选字符串数组，元素 MUST 按大小写不敏感归一化为枚举 `managedByLabel`、`originAnnotations`、`transformerAnnotations` 之一；输入顺序与重复项 MUST 保留；空数组 MUST 省略；非法元素 MUST 中断并列出合法值。

#### Scenario: 合法枚举归一化

- **WHEN** `buildMetadata` 提供 `ManagedByLabel`、`originAnnotations`、`transformerAnnotations`
- **THEN** 输出归一化为 `managedByLabel`、`originAnnotations`、`transformerAnnotations` 并保持顺序与重复项

#### Scenario: 非法枚举元素

- **WHEN** `buildMetadata` 包含不在合法集合内的字符串
- **THEN** 中断渲染并给出合法值范围

### Requirement: 通用类型、枚举与失败边界

boolean 字段 MUST 接受原生布尔值或任意大小写 `true`/`false` 字符串，缺失、`null`、空字符串与仅空白字符串 MUST 视为未设置并省略，显式 `false` MUST 输出，其他类型或非法字符串 MUST 中断。对象字段非对象时 MUST 中断为对象类型错误，数组字段非数组时 MUST 中断为数组类型错误；可选对象字段为空对象时 MUST 视为未设置并省略，必填对象字段为空对象以及数组元素为空对象时 MUST 中断。枚举字段非法值 MUST 中断并给出合法值集合。失败消息 MUST 使用 `[kustomize.kustomization]` 或 `[kustomize.definitions.<能力>]` 前缀、包含字段路径与错误原因；委托 `base.*` 时的失败 MUST 保留其自身前缀。

#### Scenario: 布尔省略与显式 false 输出

- **WHEN** boolean 字段缺失、为空白或为原生 `false`/字符串 `FALSE`
- **THEN** 缺失或空白时省略字段，显式假值输出小写 `false`

#### Scenario: 非法布尔值失败

- **WHEN** boolean 字段为 `yes`、`1` 或对象
- **THEN** 中断渲染并给出字段原因

#### Scenario: 集合类型与空对象失败

- **WHEN** 对象字段收到数组、数组字段收到对象，或列表元素为 `{}`
- **THEN** 中断渲染并给出对象/数组类型或非空原因

#### Scenario: 失败消息前缀

- **WHEN** 顶层字段或 Definitions 字段校验失败
- **THEN** 失败消息分别以 `[kustomize.kustomization]` 或 `[kustomize.definitions.<能力>]` 开头并包含字段路径

## 非目标

- 不新增 `Component` 资源模板（`kustomize.config.k8s.io/v1alpha1` `Component`）；`components` 字段只输出路径列表。
- 不处理 `imageTags`、`helmChartInflationGenerator` 两个无子页遗留字段。
- 不校验路径、文件、URL、镜像、正则、fieldPath 语法是否存在或可解析；不模拟 kustomize 的 name reference、vars 引用、标签冲突、patch 内容格式等运行期语义。
- 不解析 `generators`、`transformers`、`validators` 字符串中的内联 KRM 内容。
- 不注入 kustomize 默认值（如 `sortOptions.order`、`valuesMerge`、`behavior`、secret `type`）；不输出 `status`、`---`、弃用警告或自动生成注释。
- 不向仓库提交完整可构建支撑文件树；本 change 不修改 `docs/` 与根 `README.md`。
