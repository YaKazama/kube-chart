# batch.jobSpec.template.spec.restartPolicy 收窄任务

## 实施

- [x] T1 `templates/api-resources/Batch/_CronJob.tpl`、`templates/api-resources/Apps/_Deployment.tpl`、`templates/api-resources/Apps/_DaemonSet.tpl`、`templates/api-resources/Apps/_ReplicaSet.tpl`、`templates/api-resources/Apps/_StatefulSet.tpl`、`templates/api-resources/Apiregistration/_APIService.tpl`：在各自既有 `_kind` 设置旁追加 `set . "_rkind" "<Kind>"`，并同步更新整体契约的边界说明；对应 `新增 _rkind 并保留 _pkind 作父级身份旧键`。
- [x] T2 `templates/api-resources/Apps/_StatefulSetSpec.tpl`：`volumeClaimTemplates` 在 `range` 外读取一次上层 `_rkind`，元素注入键由 `_kind=StatefulSetSpec` 改为该取值；同步更新该字段注释与整体契约；对应 `volumeClaimTemplates 的元素级注入保留但换键`、`PVC 三处改动必须同步`。
- [x] T3 `templates/api-resources/Core/_PersistentVolumeClaim.tpl`：`$isParent` 改为 `eq $_rkind "StatefulSet"`；顶层分支解析 `_rkind=PersistentVolumeClaim`；metadata 注入 `_kind=PersistentVolumeClaim` 与当前 `_rkind`，并 `unset _pkind` 防止用户数据劫持形态；同步更新字段注释与整体契约；对应 `新增 _rkind 并保留 _pkind 作父级身份旧键`、`PVC 三处改动必须同步`。
- [x] T4 `templates/api-resources/Definitions/_ObjectMeta.tpl`：保留 `$_pkind` 读取与 `$effectiveKind := coalesce $_pkind $_kind`；新增 `$_rkind` 读取；`$isPvcRestricted` 改为 `_pkind` 或 `_rkind` 任一命中，`$isPvcFull` 改为 `_pkind` 为空且 `_rkind` 为空或为 `PersistentVolumeClaim`；`omit` 列表同时保留 `_pkind` 并加入 `_rkind`；同步更新整体契约的 PVC 模式、边界与入参条目；对应 `objectMeta 有效身份保持 _pkind 优先`、`PVC 三处改动必须同步`。
- [x] T5 `templates/api-resources/Core/_PodSpec.tpl`：`restartPolicy` 闭环开头以 `alias false` 读取 `_rkind`，`$allows` 按 `has $_rkind (list "Job" "CronJob")` 取 `Never`、`OnFailure` 或 `Always`、`Never`、`OnFailure`，归一化为空且为 Job 身份时兜底 `Never`；同步更新字段注释与整体契约 `restartPolicy` 条目；对应 `restartPolicy 在同一字段闭环内收窄并兜底`、`控制键统一关闭别名`。
- [x] T6 `templates/api-resources/Definitions/_ObjectMeta.tpl`：整体契约的边界与入参条目恢复 `_pkind` 优先于 `_kind` 的有效身份说明，与 `coalesce $_pkind $_kind` 及受限/全字段判定一致；对应 `objectMeta 有效身份保持 _pkind 优先`。

## 验证

- [x] V1 `/tmp/sd-kube-chart/` 最小 application Chart（真实 `templates/base/`、`templates/api-resources/Definitions/`，以及本次涉及的 `Batch/`、`Apps/`、`Core/`、`Apiregistration/` 模板；无 fixture）：CronJob 路径下 `restartPolicy` 为 `Never`、`OnFailure`、`onfailure` 时 `/opt/homebrew/bin/helm template` 渲染成功并输出官方拼写。
- [x] V2 同上：CronJob 路径下 `restartPolicy` 为 `Always`、`always` 时渲染失败，失败消息含 `Never`、`OnFailure`。
- [x] V3 同上：CronJob 路径下 `restartPolicy` 缺失、`null`、`""`、`"   "` 时均输出 `restartPolicy: Never`；为 `OnFailure` 时输出 `OnFailure` 且不出现 `Never`。
- [x] V4 同上：Deployment、DaemonSet、ReplicaSet、StatefulSet 的 `restartPolicy` 为 `Always` 时渲染成功；缺省时不输出；无 `_rkind` 直接调用 `core.podSpec` 时 `Always` 仍成功。
- [x] V5 同上：StatefulSet 提供 `volumeClaimTemplates`（含 `pvcAnnotations`、`pvcLabels`、`name`）时，元素按受限模式输出——`pvcAnnotations` 转 `annotations`、`pvcLabels` 转 `labels`、`name` 输出，且不含 `apiVersion` 与 `kind`。
- [x] V6 同上：直接调用 `core.persistentVolumeClaim` 时按全字段模式输出——`pvcAnnotations` 转 `annotations`、`pvcLabels` 丢弃、含 `apiVersion: v1` 与 `kind: PersistentVolumeClaim`；`definitions.ephemeralVolumeSource` 的 `volumeClaimTemplate` 路径输出不变。
- [x] V6b 同上：`definitions.objectMeta` 收到 `_kind=PersistentVolumeClaim` + `_pkind=StatefulSetSpec`（无 `_rkind`）时走受限模式且 `pvcLabels` 合并进 `labels`；收到 `_kind=PersistentVolumeClaim` 且 `_pkind`、`_rkind` 均为空时走全字段模式；顶层 PVC 的 `metadata` 携带 `_pkind=StatefulSetSpec` 时仍走全字段模式。
- [x] V7 同上：CronJob 三层 metadata 的 `jobAnnotations`、`jobLabels`、`podAnnotations`、`podLabels` 各归其位，嵌套层 `name` 与 `namespace` 被抑制。
- [x] V8 同上：所有成功输出不含 `_rkind` 与 `_pkind`；`core.persistentVolumeClaim` 不再写入 `_pkind`，`definitions.objectMeta` 仍读取它；`apiregistration.apiService` 以 RFC1035 合法名称渲染时输出不含 `_rkind`。
- [x] V9 静态检查全部写文件的注释位置、空白、冲突标记、块开闭与文件末尾换行；不声明完整 Chart 发布检查。
