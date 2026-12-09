# core.persistentVolumeClaim 设计

## 技术目标

- capability：`core.persistentVolumeClaim`
- capability：`definitions.objectMeta`
- artifact-type：Helm library Chart 命名模板
- target：`templates/api-resources/Core/_PersistentVolumeClaim.tpl` 中的 `core.persistentVolumeClaim`
- target：`templates/api-resources/Definitions/_ObjectMeta.tpl` 中的 `definitions.objectMeta`

## 设计决策

### Decision: 保留 `_rkind` 双入口并只重写顶层分支

- requirements：`命名模板标识与调用上下文`、`入口形态判定`、`嵌入形态`
- choice：继续以 `base.get` 关闭别名读取 `_rkind`；`StatefulSet` 走嵌入分支，其余走顶层分支。嵌入分支的 `metadata` / `spec` 嵌套读取、控制键注入与受限委托逻辑保持现状，不修改 `apps.statefulSetSpec`。
- rationale：`_rkind` 已是现有私有控制键，`apps.statefulSetSpec.volumeClaimTemplates` 是唯一嵌入调用方且其元素结构为嵌套 `{metadata, spec}`；draft 明确本 change 不修改该调用方。

### Decision: 顶层扁平输入并透传 `.`

- requirements：`顶层输入形态`
- choice：顶层分支直接在 `.` 上写入 `_rkind` 与 `_kind` 为 `PersistentVolumeClaim`、移除用户 `_pkind`，然后以 `.` 调用 `definitions.objectMeta` 与 `core.persistentVolumeClaimSpec`；不读取、不构造 `metadata` / `spec` 子 map。
- rationale：两个子模板都从自身上下文的顶层读取字段，只有扁平形态才能满足 draft 的 `.` 原样透传要求；该模式与 `core.configMap`、`core.node`、`core.persistentVolume` 以及 `examples/PersistentVolume.yaml` 的扁平 values 形态一致。

### Decision: 顶层固定身份与官方字段顺序

- requirements：`顶层资源标识与字段顺序`
- choice：以 `nindent 0 ""` 固定输出 `apiVersion: "v1"` 与 `kind: "PersistentVolumeClaim"`，随后输出 `metadata` 与 `spec`，不实现 `status` 分支，不输出文档分隔符；输入中的 `apiVersion`、`kind`、`status` 不参与输出。
- rationale：[`kubernetes-api-v1.36.html`](../../references/kubernetes-api-v1.36.html) 中 `PersistentVolumeClaim v1 core` 的字段表顺序为 apiVersion、kind、metadata、spec、status，spec 明确不输出 status。

### Decision: objectMeta 移除 PVC 全字段模式

- requirements：`objectMeta 的 PersistentVolumeClaim 模式`、`objectMeta PVC 全字段模式`（REMOVED）
- choice：删除 `_ObjectMeta.tpl` 中 `$isPvcFull` 判定与其整个分支块；`PersistentVolumeClaim` 身份统一走后置的通用分支，由白名单输出 `annotations`、`generateName`、`labels`、`name`、`namespace`。
- rationale：全字段模式以 `omit` 输出除控制键外的全部键，顶层改为扁平输入后会把 `accessModes`、`resources`、`storageClassName` 等 spec 字段写入 `metadata`；白名单模式同时消除该泄漏并与其它顶层资源行为一致。

### Decision: PVC 非受限注解来源改为 annotations

- requirements：`objectMeta 的 PersistentVolumeClaim 模式`、`顶层 metadata 渲染`
- choice：删除通用分支中 `eq $effectiveKind "PersistentVolumeClaim"` 到 `pvcAnnotations` 的映射；PVC 非受限模式与通用资源一样读取 `annotations`，受限模式仍显式使用 `pvcAnnotations`。
- rationale：draft 确认顶层注解唯一来源为 `annotations`，且 `pvcAnnotations` 在顶层必须静默忽略；`pvcLabels` 在白名单模式下不在输出范围内，同样自然忽略。

### Decision: PVC 非受限模式输出 namespace

- requirements：`objectMeta 的 PersistentVolumeClaim 模式`、`顶层 metadata 渲染`
- choice：把 `PersistentVolumeClaim` 从 `_ObjectMeta.tpl` namespace 条件中的身份排除列表移除，由 `not $isPvcRestricted` 单独排除受限模式。
- rationale：顶层 PVC 是命名空间资源，draft 要求缺省输出 `namespace: default`；受限模式（PVC 模板）不得携带 namespace，`$isPvcRestricted` 已能独立表达该排除。

### Decision: spec 委托与空输出失败

- requirements：`顶层 spec 委托与必填`
- choice：以 `base.get` 取值语义不适用（扁平上下文即 `.`），直接 `include "core.persistentVolumeClaimSpec" . | fromYaml`，`base.isFromYamlError` 排除解析错误后，结果为空即 `fail "[core.persistentVolumeClaim] spec: core.persistentVolumeClaimSpec returned empty output"`；非空时以 `base.field` + `base.map` 输出 `spec`。
- rationale：`core.persistentVolumeClaimSpec` 在全字段缺失时返回空内容，draft 明确“spec 不能为空”以该空输出为唯一判据，不要求 `resources.requests.storage` 非空。

### Decision: 嵌入分支保持不变

- requirements：`嵌入形态`
- choice：嵌入分支继续用 `base.get` 读取 `metadata` 与 `spec`、注入 `_kind=PersistentVolumeClaim` 与当前 `_rkind`、`unset _pkind`，并以 `required` 模式读取 `spec`；`metadata` 空输出时中断的条件保持。
- rationale：受限模式的输入结构与三个白名单字段由 `apps.statefulSetSpec.volumeClaimTemplates` 的既有契约决定，本 change 未获授权修改。

### Decision: 统一失败前缀

- requirements：`顶层 metadata 渲染`、`顶层 spec 委托与必填`
- choice：`core.persistentVolumeClaim` 主动失败统一使用 `[core.persistentVolumeClaim] <字段路径>:` 前缀；`definitions.objectMeta`、`core.persistentVolumeClaimSpec`、`base.*` 的错误保留其自身前缀。
- rationale：遵循项目统一失败信息约定，便于定位来源。

## 依赖契约

### Dependency: `definitions.objectMeta`

- availability：`existing`
- source：`templates/api-resources/Definitions/_ObjectMeta.tpl`
- operation：`update`
- input：顶层形态为带 `_kind=PersistentVolumeClaim`、`_rkind=PersistentVolumeClaim` 且无 `_pkind` 的扁平 `.`；嵌入形态为注入 `_kind=PersistentVolumeClaim` 与 `_rkind=StatefulSet` 的 metadata map
- output：可嵌入 `metadata` 下的 ObjectMeta YAML 字段片段的 YAML 字符串；顶层形态只含白名单字段，嵌入形态只含 `annotations`、`labels`、`name`；名称缺失或非法输入时中断
- ownership：`definitions.objectMeta` 负责 PVC 两种模式的字段范围、注解与标签来源、名称与 namespace 规则；`core.persistentVolumeClaim` 只负责控制键注入、错误保护与 `metadata` 外层字段渲染

### Dependency: `core.persistentVolumeClaimSpec`

- availability：`existing`
- source：`templates/api-resources/Core/_PersistentVolumeClaimSpec.tpl`
- operation：`consume`
- input：扁平 `.`，或嵌入形态的 `spec` 子 map
- output：可嵌入 `spec` 下的 `PersistentVolumeClaimSpec` YAML 字段片段；全部字段无有效输出时为空字符串
- ownership：子模板负责全部 `PersistentVolumeClaimSpec` 字段的取值、枚举、校验与渲染；`core.persistentVolumeClaim` 只负责空输出与解析错误保护、`spec` 外层字段渲染

### Dependency: `base.get`

- availability：`existing`
- source：`templates/base/_get.tpl`
- operation：`consume`
- input：`list [上下文 map, 点分路径 string, (dict 选项)]`；读取 `_rkind` 时使用 `dict "alias" false`，读取嵌入形态 `metadata` / `spec` 时 `spec` 传 `required=true`
- output：可交 `fromYaml` 的 YAML 字符串；非必填路径全部缺失时为空输出，必填路径缺失时中断
- ownership：`base.get` 负责多数据源取值、别名、合并与序列化；调用方负责解析、错误检查与字段生效判断

### Dependency: `base.field`

- availability：`existing`
- source：`templates/base/_field.tpl`
- operation：`consume`
- input：`list [key string, value, "base.map"]`
- output：单个字段 YAML 片段；value 渲染为空时不输出字段
- ownership：`base.field` 只渲染已归一化值；调用方负责字段存在性与输出条件

### Dependency: `base.map`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：经 `fromYaml` 恢复的 map
- output：`toYamlPretty` 格式化的 YAML 字符串；非 map 输入中断
- ownership：`base.map` 执行最终 map 类型门禁与序列化；字段语义由调用方负责

### Dependency: `base.isFromYamlError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：任意 `fromYaml` 返回值
- output：布尔字符串 `"true"` / `"false"`
- ownership：只识别解析错误；错误处理与空值判断由调用方负责

### Dependency: `base.name`

- availability：`existing`
- source：`templates/base/_k8s.tpl`
- operation：`consume`
- input：扁平 `.` 或受限制的 `dict "name" <name>`；由 `definitions.objectMeta` 调用
- output：归一化并校验后的名称字符串；`fullname` 与 `name` 均缺失时中断
- ownership：`base.name` 负责名称取值优先级、标准化与 RFC 校验；`definitions.objectMeta` 负责调用时机与引号标量输出

### Dependency: `base.labels`

- availability：`existing`
- source：`templates/base/_k8s.tpl`
- operation：`consume`
- input：扁平 `.`（非受限模式）或 `dict "labels" <pvcLabels> "name" <name>`（受限模式）
- output：标签 map 的 YAML 字符串；标签集合为空时回退为 name 标签
- ownership：`base.labels` 负责标签合并、`helmLabels` / `justNameLabel` 归一化与 name 标签缺省；`definitions.objectMeta` 负责来源选择

### Dependency: `base.namespace`

- availability：`existing`
- source：`templates/base/_k8s.tpl`
- operation：`consume`
- input：扁平 `.`
- output：按 RFC1123 校验后的 namespace 字符串；缺失时返回 `default`；非法时中断
- ownership：`base.namespace` 负责取值、标准化与校验；`definitions.objectMeta` 负责是否输出该字段

## 代码边界

### `templates/api-resources/Core/_PersistentVolumeClaim.tpl`

- access：`write`
- operations：`update` `core.persistentVolumeClaim` 的顶层分支与整体契约注释。
- writable-scopes：`core.persistentVolumeClaim` 定义内的整体契约注释、`_rkind` 判定后的顶层 `apiVersion` / `kind` / `metadata` / `spec` 处理块；嵌入分支的处理代码保持现状。

### `templates/api-resources/Definitions/_ObjectMeta.tpl`

- access：`write`
- operations：`remove` `$isPvcFull` 判定及其分支块；`update` PVC 非受限注解来源、namespace 身份排除列表与契约注释的 PVC 模式段落。
- writable-scopes：`definitions.objectMeta` 定义内的 PVC 模式判定行、原全字段模式分支块、通用分支的 `$annotationsPath` 选择、namespace 条件中的身份排除列表、以及 PVC 模式相关契约注释条目。

### `templates/api-resources/Core/_PersistentVolumeClaimSpec.tpl`

- access：`read`
- operations：`consume` `core.persistentVolumeClaimSpec`。

### `templates/api-resources/Apps/_StatefulSetSpec.tpl`

- access：`read`
- operations：`consume` `volumeClaimTemplates` 的嵌入调用契约，确认本 change 不修改其上下文构造。

### `templates/base/_get.tpl`

- access：`read`
- operations：`consume` `base.get`。

### `templates/base/_field.tpl`

- access：`read`
- operations：`consume` `base.field`。

### `templates/base/_types.tpl`

- access：`read`
- operations：`consume` `base.map`。

### `templates/base/_convert.tpl`

- access：`read`
- operations：`consume` `base.isFromYamlError`、`base.string.normalize`。

### `templates/base/_k8s.tpl`

- access：`read`
- operations：`consume` `base.name`、`base.labels`、`base.namespace`、`base.rfc`。

## 验证设计

- 最小有效（真实依赖）：扁平 `.` 仅提供 `name` 与 `accessModes`，断言输出 `apiVersion: v1`、`kind: PersistentVolumeClaim`、`metadata.name`、`metadata.namespace: default`、`spec.accessModes`，且无 `status`。
- 较完整有效（真实依赖）：扁平 `.` 提供 `fullname`、`name`、`namespace`、`labels`、`annotations`、`pvcAnnotations`、`pvcLabels`、`accessModes`、`resources.requests.storage`、`storageClassName`；断言 `fullname` 优先、`metadata` 只含白名单字段、`pvcAnnotations` / `pvcLabels` 不出现且不中断、spec 字段不进入 metadata。
- 固定身份与 status（真实依赖）：扁平 `.` 提供错误的 `apiVersion`、`kind` 与 `status`；断言输出仍为 `v1` 与 `PersistentVolumeClaim`，且无 `status`。
- 顶层关键失败（真实依赖）：扁平 `.` 无任何 `core.persistentVolumeClaimSpec` 识别字段、`name` 与 `fullname` 均缺失、`annotations` 值非 string；断言分别中断并保留对应前缀。
- 嵌入形态（真实依赖 + 真实调用方）：经 `apps.statefulSetSpec.volumeClaimTemplates` 提供 `metadata.name` / `pvcLabels` / `pvcAnnotations` 与 `spec.accessModes`，断言数组元素只含 `metadata` 与 `spec`，且不含 `apiVersion` 与 `kind`。
- 嵌入形态失败（真实依赖）：`volumeClaimTemplates` 元素 `metadata` 缺 `name`、`spec` 为空；断言中断。
- 回归（真实依赖）：以 `Deployment`、`Namespace`、`PodTemplateSpec`、`PersistentVolumeClaimTemplate` 等既有身份直接调用 `definitions.objectMeta`，断言输出与本 change 前一致。
