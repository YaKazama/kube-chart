# 核心命名模板 core.persistentVolume 设计

## 技术目标

- capability：`core.persistentVolume`
- artifact-type：Helm 命名模板（Kubernetes 原生 API 资源层）
- target：`templates/api-resources/Core/_PersistentVolume.tpl` 中的 `core.persistentVolume`

## 设计决策

### Decision: 固定顶层标识并按官方字段顺序输出

- requirements：`顶层资源标识与字段顺序`
- choice：以 `nindent 0 ""` 固定输出 `apiVersion: "v1"` 与 `kind: "PersistentVolume"`，随后按顺序输出 `metadata` 与 `spec`，不实现 `status` 分支，不输出文档分隔符。
- rationale：spec 要求固定顶层标识与官方字段顺序；[`kubernetes-api-v1.36.html`](../../references/kubernetes-api-v1.36.html) 的 `PersistentVolume v1 core` 字段表顺序为 apiVersion、kind、metadata、spec、status，且 spec 明确不输出 status。

### Decision: 复用 core.node 的 metadata 委托模式并移除 namespace

- requirements：`metadata 渲染`
- choice：在 `.` 上原地写入 `_kind`、`_rkind` 为 `PersistentVolume` 并移除 `_pkind`，把 `.` 传给 `definitions.objectMeta`；`fromYaml` 恢复并排除解析错误后 `omit` `namespace`，结果非空时以 `base.field` + `base.map` 输出 `metadata`。
- rationale：spec 要求 metadata 由 `definitions.objectMeta` 单一来源渲染且不输出 namespace；该共享模板当前只对 PodTemplateSpec、JobTemplateSpec、PersistentVolumeClaimTemplate、PersistentVolumeClaim、Namespace、RBAC、CertificateSigningRequest、ClusterTrustBundle 等身份排除 namespace，[`_Node.tpl`](../../../templates/api-resources/Core/_Node.tpl) 已确立由集群级资源模板在委托后 `omit` `namespace` 的同类模式；身份控制键原地写入属于工程规则允许的模板自身所有权写入。

### Decision: 以同一上下文占位委托 core.persistentVolumeSpec

- requirements：`spec 委托`
- choice：直接以 `.` 调用 `core.persistentVolumeSpec`，`fromYaml` 恢复并排除解析错误后，结果非空时以 `base.field` + `base.map` 输出 `spec`；不读取 `.spec` 子 map，不在本 change 定义该命名模板。
- rationale：spec 固定子模板名称与“与 `core.persistentVolume` 相同的 `.`”入参契约，draft 明确本 change 只占位引用而不创建该子模板，因此只能作为 `unavailable` 依赖引用。

## 依赖契约

### Dependency: `definitions.objectMeta`

- availability：`existing`
- source：`templates/api-resources/Definitions/_ObjectMeta.tpl`
- operation：`consume`
- input：`PersistentVolume` 顶层上下文，含 `_kind` 与 `_rkind` 为 `PersistentVolume`、已移除 `_pkind`，以及 `name`、`fullname`、`generateName`、`labels`、`annotations`、`namespace` 等 metadata 字段
- output：可嵌入 `metadata` 下的 ObjectMeta YAML 字段片段，可能包含 `namespace`；非法入参中断渲染
- ownership：该模板负责 annotations、labels、name、generateName、namespace 的内容与失败边界；`core.persistentVolume` 负责在委托结果中移除 `namespace` 并输出 `metadata` 键

### Dependency: `core.persistentVolumeSpec`

- availability：`unavailable`
- source：无
- operation：`consume`
- input：与 `core.persistentVolume` 相同的 `.` 上下文
- output：可嵌入 `spec` 下的 `PersistentVolumeSpec` YAML 字段片段；空内容表示不输出 `spec`
- ownership：该子模板负责 `PersistentVolumeSpec` 全部字段，本 change 不实现，也不为其定义占位 `define`；未提供时由 Helm 以未定义模板中断渲染

### Dependency: `base.field`

- availability：`existing`
- source：`templates/base/_field.tpl`
- operation：`consume`
- input：三元 `list <key> <value> <渲染模板>`，`key` 为 `metadata` 或 `spec`，`value` 为经 `fromYaml` 恢复的 map，渲染模板为 `base.map`
- output：单个字段 YAML 片段；渲染结果为空时不输出字段
- ownership：该模板负责字段渲染与空输出省略；本模板负责字段生效判断与键名

### Dependency: `base.map`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：map 值，作为 `base.field` 的渲染模板
- output：缩进后的 map YAML；非 map 输入中断
- ownership：该模板负责最终类型门禁与渲染；本模板不重复 `kindIs` 检查

### Dependency: `base.isFromYamlError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`fromYaml` 的返回值
- output：字符串 `true` 或 `false`
- ownership：该模板负责解析错误判定；本模板负责在判定为错误时中断

## 代码边界

### `templates/api-resources/Core/_PersistentVolume.tpl`

- access：`write`
- operations：`add` 命名模板 `core.persistentVolume` 及其整体契约注释
- writable-scopes：`core.persistentVolume` 的 define 块与紧邻其上的整体契约注释

## 验证设计

- 最小有效输入：`/tmp/sd-kube-chart/` 最小 application Chart 提供同名 `core.persistentVolumeSpec` fixture 与含 `name`、单个 spec 字段的上下文，断言输出依次包含 `apiVersion`、`kind`、`metadata`、`spec`。
- 较完整有效输入：输入 `annotations`、`labels`、`name`、`namespace` 与 `status`，断言 `metadata` 含 `annotations`、`labels`、`name` 且不含 `namespace`，输出不含 `status`。
- 关键失败输入：fixture 的 `core.persistentVolumeSpec` 返回非法 YAML，断言渲染中断且错误信息包含 `[core.persistentVolume] spec`。
- 依赖边界：真实依赖为 `definitions.objectMeta` 与 `base.*`；`core.persistentVolumeSpec` 为同名 fixture，只证明本模板的调用与分支行为，不代表真实 `PersistentVolumeSpec` 集成。
