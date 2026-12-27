# Kustomize 模板与完整示例任务

## 实施

- [x] T1 `templates/extensions/kustomize/Definitions/_StringMap.tpl`：新增 `kustomize.definitions.stringMap`，校验 string 到 string 映射并输出 `base.map` 结果。
- [x] T2 `templates/extensions/kustomize/Definitions/_Selector.tpl`：新增 `kustomize.definitions.selector`，按固定顺序输出可选字符串 `group`、`version`、`kind`、`name`、`namespace`、`labelSelector`、`annotationSelector`。
- [x] T3 `templates/extensions/kustomize/Definitions/_FieldOptions.tpl`：新增 `kustomize.definitions.fieldOptions`，支持 `delimiter`、`encoding`、可选有符号整数 `index`（允许负数、显式 0 输出）与 `create` 布尔。
- [x] T4 `templates/extensions/kustomize/Definitions/_FieldSpec.tpl`：新增 `kustomize.definitions.fieldSpec`，输出可选字符串 `group`、`version`、`kind`、`path` 与可选布尔 `create`。
- [x] T5 `templates/extensions/kustomize/Definitions/_LegacySortOptions.tpl`：新增 `kustomize.definitions.legacySortOptions`，输出可选非空字符串数组 `orderFirst`、`orderLast`。
- [x] T6 `templates/extensions/kustomize/Definitions/_SortOptions.tpl`：新增 `kustomize.definitions.sortOptions`，`order` 枚举大小写不敏感归一化为 `legacy`/`fifo`，并委托 `legacySortOptions`。
- [x] T7 `templates/extensions/kustomize/Definitions/_PatchOptions.tpl`：新增 `kustomize.definitions.patchOptions`，输出可选布尔 `allowNameChange`、`allowKindChange`（显式 `false` 输出）。
- [x] T8 `templates/extensions/kustomize/Definitions/_Patch.tpl`：新增 `kustomize.definitions.patch`，校验 `path`/`patch` 严格二选一，输出 `path` 或块标量 `patch`，委托 `selector` 与 `patchOptions`。
- [x] T9 `templates/extensions/kustomize/Definitions/_OpenAPI.tpl`：新增 `kustomize.definitions.openAPI`，`path`/`version` 互斥二选一且非空，其余键忽略，不校验版本内置性。
- [x] T10 `templates/extensions/kustomize/Definitions/_KvPairSources.tpl`：新增 `kustomize.definitions.kvPairSources`，输出可选非空字符串数组 `literals`、`files`、`envs` 与可选非空字符串 `env`。
- [x] T11 `templates/extensions/kustomize/Definitions/_GeneratorOptions.tpl`：新增 `kustomize.definitions.generatorOptions`，输出 `labels`、`annotations` 字符串映射与可选布尔 `disableNameSuffixHash`、`immutable`。
- [x] T12 `templates/extensions/kustomize/Definitions/_ConfigMapGenerator.tpl`：新增 `kustomize.definitions.configMapGenerator`，`name` 必填，`behavior` 枚举归一化，委托 `kvPairSources` 与 `generatorOptions`。
- [x] T13 `templates/extensions/kustomize/Definitions/_SecretGenerator.tpl`：新增 `kustomize.definitions.secretGenerator`，在 `configMapGenerator` 基础上支持可选非空字符串 `type`。
- [x] T14 `templates/extensions/kustomize/Definitions/_HelmGlobals.tpl`：新增 `kustomize.definitions.helmGlobals`，输出可选非空字符串 `chartHome`、`configHome`。
- [x] T15 `templates/extensions/kustomize/Definitions/_HelmChart.tpl`：新增 `kustomize.definitions.helmChart`，`name` 必填，`valuesMerge` 枚举归一化，`valuesInline` 为任意值映射并保留原类型，其余字段按规格输出。
- [x] T16 `templates/extensions/kustomize/Definitions/_Metadata.tpl`：新增 `kustomize.definitions.metadata`，输出可选 `name`、`namespace` 与委托 `stringMap` 的 `labels`、`annotations`，不要求 `name`、不注入 Helm 标签。
- [x] T17 `templates/extensions/kustomize/Definitions/_Label.tpl`：新增 `kustomize.definitions.label`，输出 `pairs`、三个 include 布尔与 `fields` 数组并委托 `fieldSpec`，空对象中断。
- [x] T18 `templates/extensions/kustomize/Definitions/_VarTarget.tpl`：新增 `kustomize.definitions.varTarget`，`name` 必填，输出可选字符串 `apiVersion`、`group`、`version`、`kind`、`namespace`。
- [x] T19 `templates/extensions/kustomize/Definitions/_FieldSelector.tpl`：新增 `kustomize.definitions.fieldSelector`，兼容 `fieldPath`/`fieldpath`，`fieldPath` 优先、值冲突中断、输出统一为 `fieldPath`。
- [x] T20 `templates/extensions/kustomize/Definitions/_Var.tpl`：新增 `kustomize.definitions.var`，`name` 必填、`objref` 必填并委托 `varTarget`，可选 `fieldref` 委托 `fieldSelector`。
- [x] T21 `templates/extensions/kustomize/Definitions/_ReplacementSource.tpl`：新增 `kustomize.definitions.replacementSource`，非空对象，输出可选字符串与 `fieldOptions`。
- [x] T22 `templates/extensions/kustomize/Definitions/_ReplacementTarget.tpl`：新增 `kustomize.definitions.replacementTarget`，`select` 必填委托 `selector`，支持可选 `reject`、`fieldPaths` 与 `fieldOptions`。
- [x] T23 `templates/extensions/kustomize/Definitions/_Replacement.tpl`：新增 `kustomize.definitions.replacement`，校验 `path` 与内联互斥、`source`/`sourceValue` 二选一、`targets` 非空，并委托 source 与 target 模板。
- [x] T24 `templates/extensions/kustomize/Definitions/_Image.tpl`：新增 `kustomize.definitions.image`，`name` 必填、变更字段至少一个非空，按设计引号规则输出各字符串字段。
- [x] T25 `templates/extensions/kustomize/Definitions/_Replica.tpl`：新增 `kustomize.definitions.replica`，`name` 必填，`count` 必填非负整数、显式 `0` 输出、负值中断。
- [x] T26 `templates/extensions/kustomize/_Kustomization.tpl`：新增顶层 `kustomize.kustomization`，固定 `apiVersion`/`kind`，按固定顺序投影全部顶层字段并逐项委托 Definitions。
- [x] T27 `examples/kustomize/Kustomization.yaml`：新增单文件 values 结构参考（`<类型>` 占位）与可复制的最小示例、完整示例及 `nameTemplate` 片段。
- [x] T28 `examples/README.md`：新增 `kustomize.kustomization` 章节，说明调用方式与注意事项。
- [x] T29 `templates/extensions/README.md`：新增 Kustomize 文档参考章节。

## 验证

- [x] V1 `kustomize.kustomization` 最小有效与空输入：仅提供 `namePrefix`、`namespace`、`resources` 时输出固定 `apiVersion`/`kind` 与按固定顺序排列的三个字段且无空字段；空输入只输出 `apiVersion`/`kind`；未知字段被忽略。预期基于真实 `templates/base/` 依赖与临时父 Chart 渲染。
- [x] V2 `kustomize.kustomization` 完整示例与 fixture 构建：以完整 values 渲染得到字段顺序一致的 `kustomization.yaml`，放入 `/tmp` 临时支撑文件树（临时 fixture，不提交仓库）执行 `kubectl kustomize --enable-helm`，预期 exit 0 且产出 6 个 ConfigMap、1 个 Deployment、1 个 Secret、1 个 Service；同时验证 `nameTemplate` 单独渲染保留引号与模板内容。
- [x] V3 互斥与必填失败场景：`patches` 同时设 `path`/`patch`、`patchesJson6902` 缺 `target.name`、`openapi` 同时设 `path`/`version` 或均为空、`replacements` 同时设 `source`/`sourceValue` 或缺少 `targets`/`select`、`vars[].fieldref` 的 `fieldPath` 与 `fieldpath` 值冲突、生成器缺 `name`、`replicas[].count` 为负数或小数时，均中断且失败消息带 `[kustomize.kustomization]` 或 `[kustomize.definitions.<能力>]` 前缀。
- [x] V4 类型、枚举与通用规则失败场景：非法枚举 `behavior`/`valuesMerge`/`sortOptions.order`/`buildMetadata`、非法 boolean、非字符串映射值、非数组/非对象字段、空列表元素 `{}`、字符串列表中的空白或非字符串元素时，均中断并给出字段路径与原因；显式 `false` 布尔输出小写 `false`，缺失或空白省略。
- [x] V5 `kustomize.kustomization` 镜像字符串语义：`images[].name`、`newName`、`newTag`、`digest`、`tagSuffix` 提供数字或布尔样式字符串（如 `"123"`、`"1.27"`、`"true"`）时输出保留引号且 YAML 解析后仍为 string；基于真实 `templates/base/` 依赖与临时父 Chart 渲染。
