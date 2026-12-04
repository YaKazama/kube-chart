# batch.jobSpec.template.spec.restartPolicy 收窄设计

## 技术目标

- capability：`_rkind` 顶层设置
- artifact-type：既有资源模板的私有控制键
- target：`templates/api-resources/Batch/_CronJob.tpl`、`templates/api-resources/Apps/_Deployment.tpl`、`templates/api-resources/Apps/_DaemonSet.tpl`、`templates/api-resources/Apps/_ReplicaSet.tpl`、`templates/api-resources/Apps/_StatefulSet.tpl`、`templates/api-resources/Apiregistration/_APIService.tpl`、`templates/api-resources/Core/_PersistentVolumeClaim.tpl`

- capability：`core.podSpec` 的 `restartPolicy` 身份收窄与兜底
- artifact-type：既有资源模板的字段规则扩展
- target：`templates/api-resources/Core/_PodSpec.tpl` 中 `restartPolicy` 字段处理闭环

- capability：PVC 形态身份切换
- artifact-type：既有结构模板的身份判定改造
- target：`templates/api-resources/Apps/_StatefulSetSpec.tpl` 的 `volumeClaimTemplates` 注入、`templates/api-resources/Core/_PersistentVolumeClaim.tpl` 的形态判定、`templates/api-resources/Definitions/_ObjectMeta.tpl` 的身份读取

## 设计决策

### Decision: 新增 _rkind 并保留 _pkind 作父级身份旧键

- requirements：`_rkind 顶层设置`、`PVC 形态身份改用 _rkind`
- choice：新增 `_rkind` 承载顶层资源 kind；`core.persistentVolumeClaim` 不再写入 `_pkind`，但 `definitions.objectMeta` 继续读取它并与 `_rkind` 做逻辑或。
- rationale：`_pkind` 是 `definitions.objectMeta` 的既有入参契约，直接调用方仍可能按旧形态传 `_kind=PersistentVolumeClaim` + `_pkind=StatefulSetSpec`。已实测移除读取后这类输入会被判为全字段模式：受限模式丢失 `pvcLabels` 合并、全字段模式多出由 `name` 派生的 `labels` 项，与基线不符。保留读取并让 `_rkind` 与其并存，可同时支持新旧两种传参；`$effectiveKind` 仍取 `coalesce _pkind _kind`，行为不变。

### Decision: PVC 三处改动必须同步

- requirements：`PVC 形态身份改用 _rkind`
- choice：`apps.statefulSetSpec` 的元素注入、`core.persistentVolumeClaim` 的 `$isParent` 与 metadata 注入、`definitions.objectMeta` 的 `$isPvcRestricted`/`$isPvcFull` 作为一个整体同时改造，注入键由 `_kind=StatefulSetSpec` 换成 `_rkind`；`definitions.objectMeta` 的判定对 `_pkind` 与 `_rkind` 取逻辑或，以兼容旧传参。
- rationale：三者是同一约定的三个端点，任一处不同步都会导致形态误判。已实测：只改其中一部分时，STS 嵌入的 PVC 会退化为全字段模式，多出 `apiVersion`、`kind` 并丢失 `pvcLabels` 合并。

### Decision: volumeClaimTemplates 的元素级注入保留但换键

- requirements：`PVC 形态身份改用 _rkind`
- choice：在 `range` 外以 `base.get` 读取一次上层 `_rkind`，循环内对每个元素 `set` 同一取值。
- rationale：已实测 `volumeClaimTemplates` 的元素来自 `fromYamlArray`，是独立 map，不继承上下文中的 `_rkind`，因此元素级注入不可省略；取值上提到 `range` 外可避免逐项重复取值，并使注入值与上层实际身份保持一致，而非硬编码常量。

### Decision: restartPolicy 在同一字段闭环内收窄并兜底

- requirements：`restartPolicy 允许值随 _rkind 收窄`、`restartPolicy 兜底值`
- choice：在现有 `restartPolicy` 处理闭环开头读取 `_rkind`，用 `ternary (list "Never" "OnFailure") (list "Always" "Never" "OnFailure") $isJob` 选出 `$allows`；归一化结果为空且 `$isJob` 时把取值设为 `Never`；其余逻辑（`base.string.normalize`、`base.string.enum`、`base.field` 带 `$allows`）保持不变。
- rationale：允许值与兜底都只依赖身份，放在同一字段闭环可避免跨字段状态；`ternary` 一次表达两套允许值。兜底放在归一化之后、`base.field` 之前，因此显式合法值不会被覆盖；`base.field` 的允许值列表继续承担终检与合法范围提示。

### Decision: objectMeta 有效身份保持 _pkind 优先

- requirements：`PVC 形态身份改用 _rkind`
- choice：`$effectiveKind := coalesce $_pkind $_kind` 保持不变。
- rationale：`_pkind` 保留为父级身份旧键后，优先级语义仍成立；`_rkind` 只参与 PVC 两种模式的判定，不替代 `$effectiveKind`，以免影响 `PodTemplateSpec`、`JobTemplateSpec` 等既有身份路由。

### Decision: 控制键与既有 metadata 行为保持隔离

- requirements：`既有 metadata 行为不变`
- choice：`_rkind` 与 `_kind`、`_pkind` 分属独立键，`definitions.objectMeta` 仅把 `_rkind` 用于 PVC 两种模式的判定，不参与 `$effectiveKind` 的取值；`_kind` 仍按各自模板设置的结构身份路由注解、标签、name 与 namespace。
- rationale：`$effectiveKind` 若掺入 `_rkind`，会让 `PodTemplateSpec`、`JobTemplateSpec` 等既有身份被顶层 kind 覆盖，导致 `podAnnotations`/`jobAnnotations` 与 `podLabels`/`jobLabels` 的选取、以及嵌套层 `name`/`namespace` 的抑制全部失效。已实测改造后 CronJob 顶层、`jobTemplate.metadata`、`template.metadata` 三层的 `annotations`、`labels`、`name`、`namespace` 与改造前逐项一致；`ephemeralVolumeSource` → `persistentVolumeClaimTemplate` 路径亦不变。

### Decision: 控制键统一关闭别名

- requirements：`_rkind 顶层设置`
- choice：`_kind` 与 `_rkind` 均以 `include "base.get" (list . "<key>" (dict "alias" false))` 读取。
- rationale：两个键是内部私有控制字段，与 `definitions.objectMeta` 既有读取方式一致；关闭别名可防止用户数据中的 `_rkindAlias`、`_kindAlias` 意外改变资源身份。

## 依赖契约

### Dependency: `base.get`

- availability：`existing`
- source：`templates/base/_get.tpl`
- operation：`consume`
- input：`list <上下文> "_kind" (dict "alias" false)`、`list <上下文> "_rkind" (dict "alias" false)`、`list <上下文> "restartPolicy"`。
- output：YAML 字符串；未命中时为空输出。
- ownership：依赖层负责取值与序列化；本层负责身份判定、归一化与字段生效条件。

### Dependency: `base.string.normalize`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`base.get` 返回的 `restartPolicy` 原始文本。
- output：解码后的 string；空输入返回空字符串，非 string 标量或非法 YAML 标量时中断。
- ownership：只负责标量解码；本层负责 `trim` 与兜底判定。

### Dependency: `base.string.enum`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`list <已 trim 的 restartPolicy> <当前身份的允许值列表>`。
- output：允许值列表中的官方拼写；未命中时中断并给出该列表。
- ownership：只负责大小写不敏感归一；本层负责选择允许值列表。

### Dependency: `base.field`

- availability：`existing`
- source：`templates/base/_field.tpl`
- operation：`consume`
- input：`list "restartPolicy" <已归一化取值> "base.string" <当前身份的允许值列表>`。
- output：带缩进的单字段 YAML；允许值未命中时中断并给出列表。
- ownership：只负责序列化与终检；本层负责字段生效条件与兜底。

### Dependency: `definitions.objectMeta`

- availability：`existing`
- source：`templates/api-resources/Definitions/_ObjectMeta.tpl`
- operation：`update`
- input：`_kind`、`_rkind` 与父级身份旧键 `_pkind`，均按字面键读取。
- output：ObjectMeta 字段片段 YAML；受限模式为 `_kind=PersistentVolumeClaim` 且 `_pkind=StatefulSetSpec` 或 `_rkind=StatefulSet`，全字段模式为 `_kind=PersistentVolumeClaim` 且 `_pkind` 为空且 `_rkind` 为空或为 `PersistentVolumeClaim`；有效身份取 `coalesce _pkind _kind`。
- ownership：本 change 修改其身份读取、PVC 形态判定与 `omit` 列表；其余字段行为不变。

### Dependency: `core.podSpec`

- availability：`existing`
- source：`templates/api-resources/Core/_PodSpec.tpl`
- operation：`update`
- input：上下文可能含 `_rkind`。
- output：PodSpec 字段片段 YAML；`restartPolicy` 按 `_rkind` 收窄并兜底。
- ownership：本 change 只修改其 `restartPolicy` 字段闭环与相关契约注释。

### Dependency: `core.persistentVolumeClaim`

- availability：`existing`
- source：`templates/api-resources/Core/_PersistentVolumeClaim.tpl`
- operation：`update`
- input：上下文可能含 `_rkind`。
- output：PVC YAML 片段；顶层形态补充 `apiVersion` 与 `kind`。
- ownership：本 change 修改其形态判定、顶层 `_rkind` 解析与 metadata 注入；删除 `_pkind` 写入。

## 代码边界

### `templates/api-resources/Batch/_CronJob.tpl`

- access：`write`
- operations：`update` 在既有 `_kind` 设置旁追加 `_rkind`；同步更新整体契约边界说明。
- writable-scopes：资源身份设置所在行及其紧邻注释；文件整体契约注释中边界条目。

### `templates/api-resources/Apps/_Deployment.tpl`

- access：`write`
- operations：`update` 在既有 `_kind` 设置旁追加 `_rkind`；同步更新整体契约边界说明。
- writable-scopes：资源身份设置所在行及其紧邻注释；文件整体契约注释中边界条目。

### `templates/api-resources/Apps/_DaemonSet.tpl`

- access：`write`
- operations：`update` 在既有 `_kind` 设置旁追加 `_rkind`；同步更新整体契约边界说明。
- writable-scopes：资源身份设置所在行及其紧邻注释；文件整体契约注释中边界条目。

### `templates/api-resources/Apps/_ReplicaSet.tpl`

- access：`write`
- operations：`update` 在既有 `_kind` 设置旁追加 `_rkind`；同步更新整体契约边界说明。
- writable-scopes：资源身份设置所在行及其紧邻注释；文件整体契约注释中边界条目。

### `templates/api-resources/Apps/_StatefulSet.tpl`

- access：`write`
- operations：`update` 在既有 `_kind` 设置旁追加 `_rkind`；同步更新整体契约边界说明。
- writable-scopes：资源身份设置所在行及其紧邻注释；文件整体契约注释中边界条目。

### `templates/api-resources/Apiregistration/_APIService.tpl`

- access：`write`
- operations：`update` 在既有 `_kind` 设置旁追加 `_rkind`；同步更新整体契约边界说明。
- writable-scopes：资源身份设置所在行及其紧邻注释；文件整体契约注释中边界条目。

### `templates/api-resources/Apps/_StatefulSetSpec.tpl`

- access：`write`
- operations：`update` `volumeClaimTemplates` 在 `range` 外读取上层 `_rkind`，元素注入键由 `_kind=StatefulSetSpec` 改为该取值；同步更新该字段注释与整体契约。
- writable-scopes：`volumeClaimTemplates` 处理闭环及其字段注释；文件整体契约注释中该字段条目。

### `templates/api-resources/Core/_PersistentVolumeClaim.tpl`

- access：`write`
- operations：`update` 形态判定改用 `_rkind`；顶层分支解析 `_rkind=PersistentVolumeClaim`；metadata 注入 `_kind` 与 `_rkind` 并 `unset _pkind`；同步更新字段注释与整体契约。
- writable-scopes：`$isParent` 判定、顶层 `apiVersion`/`kind` 分支、metadata 注入段及其注释；文件整体契约注释中 `_kind`/`_rkind` 相关条目。

### `templates/api-resources/Core/_PodSpec.tpl`

- access：`write`
- operations：`update` `restartPolicy` 字段处理闭环，加入 `_rkind` 读取、按身份选择允许值与 Job 身份兜底 `Never`；同步更新该字段注释。
- writable-scopes：`restartPolicy` 字段处理闭环及其字段注释。该文件整体契约注释为通用行为描述，不含逐字段条目，故不在可写范围内。

### `templates/api-resources/Definitions/_ObjectMeta.tpl`

- access：`write`
- operations：`update` 增加 `_rkind` 读取、PVC 两种模式改为对 `_pkind` 与 `_rkind` 取逻辑或、`omit` 列表加入 `_rkind` 并保留 `_pkind`；同步更新整体契约中的 PVC 模式、边界与入参条目。
- writable-scopes：身份读取四行、`$isPvcRestricted`/`$isPvcFull` 两行、PVC 全字段模式的 `omit` 行；文件整体契约注释中 `PVC 模式`、`_pkind`/`_rkind`/`_kind` 边界条目与入参条目。

### `templates/base/_get.tpl`

- access：`read`
- operations：`consume` `base.get`。

### `templates/base/_convert.tpl`

- access：`read`
- operations：`consume` `base.string.normalize`、`base.string.enum`。

### `templates/base/_field.tpl`

- access：`read`
- operations：`consume` `base.field`。

## 验证设计

- 在 `/tmp/sd-kube-chart/` 新建最小 application Chart，加载真实 `templates/base/`、`templates/api-resources/Definitions/` 全部结构模板，以及本次涉及的 `Batch/`、`Apps/`、`Core/`、`Apiregistration/` 模板；无 fixture。
- CronJob 收窄与兜底：`restartPolicy` 为 `Never`、`OnFailure`、`onfailure` 通过；`Always`、`always` 中断且消息含 `Never`、`OnFailure`；缺失、`null`、`""`、`"   "` 输出 `Never`。
- 非 Job 隔离：Deployment、DaemonSet、ReplicaSet、StatefulSet 的 `Always` 通过、缺省不输出；无 `_rkind` 直接调用 `core.podSpec` 时 `Always` 通过。
- PVC 形态：StatefulSet 的 `volumeClaimTemplates` 元素按受限模式输出；顶层 PVC 按全字段模式输出并含 `apiVersion`、`kind`；`ephemeralVolumeSource` 路径不变。
- 旧键兼容：`definitions.objectMeta` 收到 `_kind=PersistentVolumeClaim` + `_pkind=StatefulSetSpec` 时仍走受限模式；`_pkind` 与 `_rkind` 均为空时走全字段模式；顶层 PVC 的 `metadata` 携带 `_pkind` 时仍走全字段模式。
- metadata 回归：CronJob 三层 metadata 的 `jobAnnotations`、`jobLabels`、`podAnnotations`、`podLabels` 各归其位，嵌套层 `name` 与 `namespace` 被抑制。
- 控制键：所有成功输出不含 `_rkind` 与 `_pkind`；`_pkind` 仅由 `definitions.objectMeta` 读取，不再由 `core.persistentVolumeClaim` 写入。
- APIService 路径：以 RFC1035 合法名称渲染 `apiregistration.apiService`，确认输出不含 `_rkind`。已实测名称含点号时会在 `base.labels` → `base.name` 处按既有 RFC1035 规则中断；该失败在 `git show HEAD` 基线上同样复现，属预存缺陷，不在本 change 的 write boundary 内，也不由本 change 改变。
- 静态检查全部写文件的注释位置、空白、冲突标记、块开闭与文件末尾换行；本 change 不声明完整 Chart 发布检查。
