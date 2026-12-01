# apps.DaemonSet 设计

## 技术目标

- capability：`apps.daemonSet`
- artifact-type：Helm 命名模板（Kubernetes 资源）
- target：`templates/api-resources/Apps/_DaemonSet.tpl` 中的 `apps.daemonSet`

- capability：`apps.daemonSetSpec`
- artifact-type：Helm 命名模板（Kubernetes 资源 spec 片段）
- target：`templates/api-resources/Apps/_DaemonSetSpec.tpl` 中的 `apps.daemonSetSpec`

## 设计决策

### Decision: 资源身份与字段委托

- requirements：`DaemonSet 资源输出`、`资源身份标识`、`metadata 与 spec 委托及失败边界`
- choice：在渲染任何字段前通过 `set` 将当前可写 map 的 `_kind` 覆盖为 `DaemonSet`，随后原地输出固定 `apiVersion` 与 `kind`；`metadata` 与 `spec` 分别执行 `include` → `fromYaml` → `base.isFromYamlError` → 显式非空检查，再交给 `base.field` 与 `base.map` 渲染。
- rationale：与 `apps.deployment` 既有结构一致；Helm 中空字符串、`null` 与空 map 经 `fromYaml` 均恢复为空 map，非空判断必须位于解析错误检查之后并由调用方负责。

### Decision: spec 最小字段闭环

- requirements：`DaemonSetSpec 字段范围`
- choice：`apps.daemonSetSpec` 只读取并渲染 `selector`、`template`，按官方 DaemonSetSpec 相对顺序先 `selector` 后 `template`；不读取、不渲染 `minReadySeconds`、`revisionHistoryLimit`、`updateStrategy`。
- rationale：`DaemonSetSpec 字段范围` 已锁定本 change 只输出 `selector` 与 `template`；未列出的键按「规格未定义的输入字段静默忽略」规则处理。

### Decision: selector 清洗与标签合并

- requirements：`selector 必填与标签合并`
- choice：`selector` 缺失时立即失败；恢复为 map 后仅保留 `matchLabels`、`matchExpressions` 及其别名字段；恢复 `base.labels` 输出，并以 `selector` 为左值执行隔离合并，使自身标签覆盖同名基础标签；清洗结果委托 `definitions.labelSelector`，返回空或无效 YAML 时失败。
- rationale：`pick` 的返回值是新 map，可原地合并而不修改 `.Values`；与 `apps.deploymentSpec` 现有 selector 处理保持一致，保证 `selector.matchLabels` 覆盖 Pod 模板标签。

### Decision: template 只读透传

- requirements：`template 必填透传`
- choice：把原始上下文只读传给 `core.podTemplateSpec`，对其返回字符串执行解析错误与非空检查后，以 `base.map` 渲染 `template`。
- rationale：PodTemplateSpec 的内部字段与必填边界归属 core 能力，当前层只负责透传、解析保护和字段外层渲染。

## 依赖契约

### Dependency: `definitions.objectMeta`

- availability：`existing`
- source：`templates/api-resources/Definitions/_ObjectMeta.tpl`
- operation：`consume`
- input：父模板当前可写 map，调用前 `_kind` 已设置为 `DaemonSet`
- output：可恢复为非空 map 的 ObjectMeta YAML 字段片段；依赖内部失败由 Helm 传播
- ownership：依赖负责 ObjectMeta 字段行为；`apps.daemonSet` 只负责设置 `_kind`、上下文传递、结构恢复和 `metadata` 外层字段渲染

### Dependency: `apps.daemonSetSpec`

- availability：`existing`
- source：`templates/api-resources/Apps/_DaemonSetSpec.tpl`（本 change 新增）
- operation：`add`
- input：`apps.daemonSet` 当前 map 上下文，只读
- output：可恢复为非空 map 的 DaemonSetSpec YAML 字段片段；内部失败由 Helm 传播
- ownership：source 由本 change 新增；依赖负责 `selector` 与 `template` 字段行为，`apps.daemonSet` 只负责上下文传递、结构恢复、非空校验和 `spec` 外层字段渲染

### Dependency: `definitions.labelSelector`

- availability：`existing`
- source：`templates/api-resources/Definitions/_LabelSelector.tpl`
- operation：`consume`
- input：仅含 `matchLabels`、`matchExpressions` 及其别名字段的清洗 selector map，`matchLabels` 必须非空
- output：非空 LabelSelector YAML map；无效 YAML 由当前模板失败，非 map 由 `base.map` 失败
- ownership：依赖负责 LabelSelector 内部字段与 `matchLabels` 必填校验；当前模板负责 `selector` 必填、字段清洗、标签合并与返回非空判定

### Dependency: `core.podTemplateSpec`

- availability：`existing`
- source：`templates/api-resources/Core/_PodTemplateSpec.tpl`
- operation：`consume`
- input：原始调用上下文，只读
- output：可恢复为非空 map 的 PodTemplateSpec YAML 字段片段；依赖内部失败由 Helm 传播
- ownership：依赖负责 PodTemplateSpec 内部字段；当前模板只负责必填委托、解析保护和返回非空判定

### Dependency: `base.get`

- availability：`existing`
- source：`templates/base/_get.tpl`
- operation：`consume`
- input：`list <当前上下文> <字段点分路径>`
- output：YAML string；缺失可选路径为空输出
- ownership：提供多层数据源取值与同级别名识别；当前模板负责字段必填、类型与生效判断

### Dependency: `base.labels`

- availability：`existing`
- source：`templates/base/_k8s.tpl`
- operation：`consume`
- input：当前上下文 map
- output：可由 `fromYaml` 恢复的标签 map YAML
- ownership：生成基础标签；当前模板负责与 `selector.matchLabels` 左优隔离合并

### Dependency: `base.isFromYamlError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：任意 `fromYaml` 返回值
- output：string boolean，仅错误 map 返回 `"true"`
- ownership：识别 Helm YAML 错误形态；当前模板负责后续非空判定和字段路径消息

### Dependency: `base.field`

- availability：`existing`
- source：`templates/base/_field.tpl`
- operation：`consume`
- input：`list <字段名> <已恢复值> "base.map"`
- output：字段 YAML string；参数或渲染类型非法时失败
- ownership：只负责字段序列化与缩进；当前模板负责字段生效条件和错误上下文

### Dependency: `base.map`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：map
- output：map YAML string；非 map 输入失败
- ownership：提供 map 最终类型门禁与序列化；当前模板负责先排除解析错误形态

## 代码边界

### `templates/api-resources/Apps/_DaemonSet.tpl`

- access：`write`
- operations：`add` `define "apps.daemonSet"`、`set "_kind"`、固定 `apiVersion` 与 `kind`、`include "definitions.objectMeta"`、`include "apps.daemonSetSpec"`、`include "base.isFromYamlError"`、`include "base.field"` 及紧邻中文契约注释
- writable-scopes：整个新文件

### `templates/api-resources/Apps/_DaemonSetSpec.tpl`

- access：`write`
- operations：`add` `define "apps.daemonSetSpec"`、`include "base.get"`、`include "base.labels"`、`include "definitions.labelSelector"`、`include "core.podTemplateSpec"`、`include "base.isFromYamlError"`、`include "base.field"` 及紧邻中文契约注释
- writable-scopes：整个新文件

### `templates/api-resources/Definitions/_ObjectMeta.tpl`

- access：`read`
- operations：`consume` `definitions.objectMeta` 当前返回契约

### `templates/api-resources/Definitions/_LabelSelector.tpl`

- access：`read`
- operations：`consume` `definitions.labelSelector` 当前返回契约

### `templates/api-resources/Core/_PodTemplateSpec.tpl`

- access：`read`
- operations：`consume` `core.podTemplateSpec` 当前返回契约

### `templates/base/_get.tpl`

- access：`read`
- operations：`consume` `base.get`

### `templates/base/_k8s.tpl`

- access：`read`
- operations：`consume` `base.labels`

### `templates/base/_convert.tpl`

- access：`read`
- operations：`consume` `base.isFromYamlError`

### `templates/base/_field.tpl`

- access：`read`
- operations：`consume` `base.field`

### `templates/base/_types.tpl`

- access：`read`
- operations：`consume` `base.map`

## 验证设计

- 在 `/tmp/sd-kube-chart/` 新建的最小 application Chart 中加载两个 write boundary 与全部真实 read boundary；除本 change 新增的 `apps.daemonSetSpec` 外所有依赖均已存在，不使用同名 fixture。
- 最小有效场景覆盖 `name`、空 `selector` 与含 `containers` 的 Pod 模板，验证字段顺序、`selector.matchLabels` 补齐以及无 `status`、无 `---`。
- 较完整有效场景覆盖 `labels`、`annotations`、`namespace`、`selector.matchLabels` 覆盖基础标签、`selector.matchExpressions` 字符串与对象写法，以及被忽略的 `minReadySeconds`、`revisionHistoryLimit`、`updateStrategy`。
- 关键失败场景覆盖 `selector` 缺失、标量 `selector` 中断、`containers` 缺失导致的 Pod 模板失败，以及 metadata 缺少 `name`。
- 只执行 `helm template` 轻量验证，不声明完整 Chart 发布检查。
