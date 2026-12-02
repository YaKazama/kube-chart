# core.persistentVolumeClaim 设计

## 技术目标

- capability：`core.persistentVolumeClaim`
- capability：`definitions.objectMeta`
- artifact-type：Helm library Chart 命名模板
- target：`core.persistentVolumeClaim` @ `templates/api-resources/Core/_PersistentVolumeClaim.tpl`
- target：`definitions.objectMeta` @ `templates/api-resources/Definitions/_ObjectMeta.tpl`

## 设计决策

### Decision: 使用 `_kind` 选择双入口

- requirements：`入口判定`
- choice：以原生 map 为上下文，读取调用方上下文的 `_kind`；`StatefulSetSpec` 进入父模板嵌入形态，其他值或空值进入顶层资源形态，不中断；顶层不要求调用方提供 `_kind=PersistentVolumeClaim`，核心模板在委托 objectMeta 前注入该控制键；入口判定不读取 `_pkind`，注入 metadata 的 `_kind` / `_pkind` 不影响入口。
- rationale：用户已确认仅 `StatefulSetSpec` 为父模板标记，其余值默认顶层；`_pkind` 仅作为 objectMeta 的资源身份控制键。

### Decision: metadata 统一委托 objectMeta

- requirements：`父模板嵌入形态`、`顶层资源形态`
- choice：`core.persistentVolumeClaim` 只负责读取 `metadata` map、注入 `_kind` / `_pkind` 控制键并委托 `definitions.objectMeta`；不在本模板内过滤、排序或渲染 metadata 字段。
- rationale：用户要求 PVC 元数据判断统一由 `definitions.objectMeta` 承担；集中后核心模板只保留入口判定与结构渲染。

### Decision: objectMeta PVC 受限模式

- requirements：`父模板嵌入形态`、`objectMeta PVC 元数据模式`
- choice：`definitions.objectMeta` 在 `_kind=PersistentVolumeClaim` 且 `_pkind=StatefulSetSpec` 时启用 PVC 受限模式；显式以 `pvcAnnotations` 为注解来源、以 `pvcLabels` 为标签来源并跳过 `namespace`，`pvcLabels` 为空时沿用 `base.labels` 的 `name` 标签缺省，名称只读取 `name` 并委托 `base.name`，不读取 `fullname` / `generateName`，要求 `name` 非空；只输出 `annotations`、`labels`、`name`，并省略其他字段。
- rationale：父模板只允许这三个字段；复用现有 PVC 注解来源、名称与标签规则，避免在核心模板重复实现。

### Decision: objectMeta PVC 全字段模式

- requirements：`顶层资源形态`、`objectMeta PVC 元数据模式`
- choice：`definitions.objectMeta` 在 `_kind=PersistentVolumeClaim` 且 `_pkind` 缺失或为空时启用全字段模式；删除 `_kind`、`_pkind`、`pvcAnnotations`、`pvcAnnotationsAlias`、`pvcLabels`、`pvcLabelsAlias`、`annotations` 与 `annotationsAlias`，将 `pvcAnnotations` 解析并写回为 `annotations`，再通过 `base.map` 输出其余全部原生 metadata 字段。
- rationale：顶层要求完整保留原生 metadata；直接输出 map 可覆盖 `finalizers`、`ownerReferences` 等现有 ObjectMeta 白名单之外的字段。

### Decision: 控制键注入

- requirements：`父模板嵌入形态`、`顶层资源形态`
- choice：核心模板在已解析的 metadata map 上直接设置父模板形态的 `_kind=PersistentVolumeClaim`、`_pkind=StatefulSetSpec`，或顶层形态的 `_kind=PersistentVolumeClaim` 并移除 `_pkind`；不复制调用方上下文。
- rationale：metadata map 来自 `base.get` 输出后的 YAML 解析结果，属于本模板局部数据，直接注入不会污染 `.Values` 或调用方原始 map。

### Decision: 固定资源身份与 spec 委托

- requirements：`顶层资源形态`、`spec 委托`
- choice：顶层形态固定输出 `apiVersion: v1` 与 `kind: PersistentVolumeClaim`，忽略输入中的同名字段。两种形态的 `spec` 均先校验为非空 map，再委托 `core.persistentVolumeClaimSpec`，子模板返回非法 YAML 或空输出时中断。
- rationale：用户已确认顶层身份为固定值；`PersistentVolumeClaimSpec` 字段行为已由现有能力覆盖，父模板只负责必填判断、委托与结构渲染。

### Decision: StatefulSet 调用方注入父级身份

- requirements：`入口判定`、`父模板嵌入形态`、`StatefulSet 调用集成`
- choice：`apps.statefulSetSpec` 在调用 `core.persistentVolumeClaim` 前对每个已解析的 `volumeClaimTemplates` 元素直接设置 `_kind=StatefulSetSpec` 后传入；同时更新该字段的契约注释。
- rationale：当前调用方未提供 `_kind`，子模板无法判定父模板嵌入形态；该元素来自 `fromYamlArray` 的局部解析结果，直接设置不会修改 `.Values` 或调用方原始上下文，且避免深拷贝开销。

### Decision: 统一失败前缀

- requirements：`入口判定`、`父模板嵌入形态`、`顶层资源形态`、`spec 委托`
- choice：核心模板主动失败使用 `[core.persistentVolumeClaim] <字段路径>:` 前缀；委托 `base.*`、`definitions.objectMeta` 与 `core.persistentVolumeClaimSpec` 的错误保留其自身前缀。
- rationale：遵循项目统一错误边界，便于定位来源。

## 依赖契约

### Dependency: `definitions.objectMeta`

- availability：`existing`
- source：`templates/api-resources/Definitions/_ObjectMeta.tpl`
- operation：`update`
- input：PVC metadata map；父模板附加 `_kind=PersistentVolumeClaim` 与 `_pkind=StatefulSetSpec`，顶层附加 `_kind=PersistentVolumeClaim` 且不提供 `_pkind`
- output：ObjectMeta 字段片段的 YAML 字符串；非法输入或名称缺失时中断
- ownership：objectMeta 负责 PVC 受限/全字段模式、`pvcAnnotations` 映射与字段输出；核心模板只负责读取 metadata、注入控制键、错误保护与外层 `metadata` 渲染

### Dependency: `base.get`

- availability：`existing`
- source：`templates/base/_get.tpl`
- operation：`consume`
- input：`list [上下文, 字段路径, 强制类型, 合并模式, 必填校验, 别名]`；metadata 使用默认参数，入口 `_kind` 读取显式关闭别名
- output：字段缺失时为空字符串；存在时为 YAML 字符串
- ownership：`base.get` 负责多数据源取值、别名与序列化；调用方负责解析、空值判断与字段生效条件

### Dependency: `base.field`

- availability：`existing`
- source：`templates/base/_field.tpl`
- operation：`consume`
- input：`list [key, value, 渲染模板, 允许值列表]`；核心模板用于外层 `metadata` 与 `spec`
- output：非空值输出单个 YAML 键值对；空渲染结果不输出
- ownership：`base.field` 只渲染已归一化值；调用方负责字段存在性与输出条件

### Dependency: `base.map`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：map
- output：YAML 字符串；非 map 输入中断
- ownership：objectMeta 全字段模式与核心模板 `metadata` / `spec` 外层渲染使用；字段语义由调用方负责

### Dependency: `base.isFromYamlError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`fromYaml` 返回结果
- output：字符串 `"true"` 或 `"false"`
- ownership：只识别解析错误；错误处理与字段空值判断由调用方负责

### Dependency: `base.labels`

- availability：`existing`
- source：`templates/base/_k8s.tpl`
- operation：`consume`
- input：`dict`，包含 `labels` 标签 map 与 `name` 字符串；PVC 受限模式以 `pvcLabels` 作为该 map 的来源
- output：标签 map 的 YAML 字符串，`labels` 为空时回退为 `name` 标签；非法 `labels` 输入中断
- ownership：objectMeta 受限模式负责组装入参与输出条件；标签值与缺省语义由既有能力负责

### Dependency: `base.name`

- availability：`existing`
- source：`templates/base/_k8s.tpl`
- operation：`consume`
- input：`dict`，仅包含归一化后的 `name` 字符串；PVC 受限模式不读取 `fullname`
- output：归一化后的名称字符串；不符合名称规则或缺失时中断
- ownership：objectMeta 受限模式负责调用与引号标量输出；名称规则由既有能力负责

### Dependency: `base.string.normalize`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`base.get` 返回的名称字符串
- output：按 YAML 标量语义解码后的字符串；空值与 null 返回空字符串，非 string 中断
- ownership：`base.string.normalize` 负责标量解码；objectMeta 受限模式负责空值判定与 `base.name` 调用

### Dependency: `core.persistentVolumeClaimSpec`

- availability：`existing`
- source：`templates/api-resources/Core/_PersistentVolumeClaimSpec.tpl`
- operation：`consume`
- input：原生 `PersistentVolumeClaimSpec` map
- output：字段片段 YAML；全部字段无有效输出时为空
- ownership：子模板负责全部 `PersistentVolumeClaimSpec` 字段的取值、枚举、校验与渲染；核心模板只负责必填判断、解析错误保护与 `spec` 外层字段渲染

## 代码边界

### `templates/api-resources/Definitions/_ObjectMeta.tpl`

- access：`write`
- operations：`update` `definitions.objectMeta`，新增 PVC 受限模式与 PVC 全字段模式。
- writable-scopes：`definitions.objectMeta` 定义内的 PVC 模式判定、`annotations` / `labels` / `name` / `namespace` 条件分支、`pvcLabels` 受限标签来源与全字段透传输出块。

### `templates/api-resources/Core/_PersistentVolumeClaim.tpl`

- access：`write`
- operations：`update` `core.persistentVolumeClaim` 的 metadata 处理段与整体契约注释。
- writable-scopes：`metadata` 字段注释、metadata 读取/控制键注入/委托 `definitions.objectMeta` 的代码块与整体契约注释。

### `templates/api-resources/Apps/_StatefulSetSpec.tpl`

- access：`write`
- operations：`update` `volumeClaimTemplates` 字段注释与逐项调用上下文。
- writable-scopes：`volumeClaimTemplates` 字段注释及其 `range` 内调用 `core.persistentVolumeClaim` 的上下文构造。

### `templates/api-resources/Core/_PersistentVolumeClaimSpec.tpl`

- access：`read`
- operations：`consume` `core.persistentVolumeClaimSpec`。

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
- operations：`consume` `base.labels`、`base.name`。

## 验证设计

- objectMeta 受限模式：直接以 `_kind=PersistentVolumeClaim`、`_pkind=StatefulSetSpec` 调用，metadata 含 `pvcAnnotations`、`pvcLabels`、`name` 与被忽略的 `annotations`、`labels`、`namespace`、`generateName`、`finalizers`；断言只输出 `annotations`、`labels`、`name`，`annotations` 来自 `pvcAnnotations`、`labels` 来自 `pvcLabels`，且 `pvcLabels` 缺失时回退为 `name` 标签。
- objectMeta 全字段模式：直接以 `_kind=PersistentVolumeClaim` 且无 `_pkind` 调用，metadata 含 `pvcAnnotations`、`annotations`、`name`、`namespace`、`finalizers`；断言 `pvcAnnotations` 输出为 `annotations`，输入 `annotations` 被忽略，其余字段保留。
- objectMeta 回归：以 `_kind=Deployment` 等既有身份调用，断言输出与变更前一致。
- 父模板核心调用：入口上下文 `_kind=StatefulSetSpec`，metadata 含 `pvcAnnotations`、`pvcLabels`、`name`；断言 objectMeta 收到 `_kind=PersistentVolumeClaim`、`_pkind=StatefulSetSpec`，输出 `metadata` 与 `spec`，不输出 `apiVersion`、`kind`。
- 顶层核心调用：`_kind` 缺失或为非 `StatefulSetSpec` 的其他值，输入错误 `apiVersion`/`kind`，metadata 含全字段；断言固定身份、全字段 metadata 与 `spec`。
- 关键失败：父模板 `name` 缺失；`pvcAnnotations`/`pvcLabels` 类型非法；`spec` 缺失、为空、非 map 或子树无有效输出。
- 集成有效：`apps.statefulSetSpec` 的 `volumeClaimTemplates` 提供完整 PVC 元素；断言输出数组元素来自真实 `core.persistentVolumeClaim` 与真实 `definitions.objectMeta`。
