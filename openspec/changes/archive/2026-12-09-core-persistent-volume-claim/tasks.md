# core.persistentVolumeClaim 任务

## 实施

- [x] T1 `templates/api-resources/Definitions/_ObjectMeta.tpl`：删除 `$isPvcFull` 判定及其 PVC 全字段模式分支块；删除通用分支中 `PersistentVolumeClaim` 映射到 `pvcAnnotations` 的注解来源选择；把 `PersistentVolumeClaim` 从 namespace 身份排除列表移除；同步 PVC 模式相关契约注释；对应 `Decision: objectMeta 移除 PVC 全字段模式`、`Decision: PVC 非受限注解来源改为 annotations`、`Decision: PVC 非受限模式输出 namespace`。
- [x] T2 `templates/api-resources/Core/_PersistentVolumeClaim.tpl`：重写顶层分支为扁平 `.` 输入，固定输出 `apiVersion` 与 `kind`，注入 `_kind` / `_rkind` 并移除 `_pkind` 后以 `.` 委托 `definitions.objectMeta` 与 `core.persistentVolumeClaimSpec`，`spec` 空输出或无有效字段时中断；保留嵌入分支现状；同步整体契约注释；对应 `Decision: 保留 _rkind 双入口并只重写顶层分支`、`Decision: 顶层扁平输入并透传 .`、`Decision: 顶层固定身份与官方字段顺序`、`Decision: spec 委托与空输出失败`、`Decision: 嵌入分支保持不变`、`Decision: 统一失败前缀`。

## 验证

- [x] V1 `/tmp/sd-kube-chart/` 最小有效输入：加载真实 `base/`、`_PersistentVolumeClaim.tpl`、`_ObjectMeta.tpl`、`_PersistentVolumeClaimSpec.tpl` 及其 `definitions.*` 依赖；扁平上下文仅提供 `name` 与 `accessModes` 执行 `helm template`；预期输出 `apiVersion: v1`、`kind: PersistentVolumeClaim`、`metadata.name`、`metadata.namespace: default`、`spec.accessModes`，且无 `status`。
- [x] V2 `/tmp/sd-kube-chart/` 较完整有效输入：扁平上下文提供 `fullname`、`name`、`namespace`、`labels`、`annotations`、`pvcAnnotations`、`pvcLabels`、`accessModes`、`resources.requests.storage`、`storageClassName`；预期 `fullname` 生效、`metadata` 只含白名单字段、`pvcAnnotations` 与 `pvcLabels` 不出现且不中断、spec 字段不出现在 `metadata`。
- [x] V3 `/tmp/sd-kube-chart/` 固定身份与 status：扁平上下文提供错误的 `apiVersion`、`kind` 与 `status`；预期输出仍为 `v1` / `PersistentVolumeClaim`，且无 `status`。
- [x] V4 `/tmp/sd-kube-chart/` 顶层关键失败：分别覆盖无任何 `core.persistentVolumeClaimSpec` 识别字段、`name` 与 `fullname` 均缺失、`annotations` 值非 string；预期均中断并保留对应前缀。
- [x] V5 `/tmp/sd-kube-chart/` 嵌入形态：经真实 `apps.statefulSetSpec` 的 `volumeClaimTemplates` 提供 `metadata.name` / `pvcLabels` / `pvcAnnotations` 与 `spec.accessModes`；预期数组元素只含 `metadata` 与 `spec`，不含 `apiVersion` 与 `kind`。
- [x] V6 `/tmp/sd-kube-chart/` 嵌入形态失败：`volumeClaimTemplates` 元素 `metadata` 缺 `name`，以及 `spec` 为空；预期均中断。
- [x] V7 `/tmp/sd-kube-chart/` objectMeta 回归：以 `Deployment`、`Namespace`、`PodTemplateSpec`、`PersistentVolumeClaimTemplate` 等既有身份直接调用 `definitions.objectMeta`；预期输出与本 change 前一致。
