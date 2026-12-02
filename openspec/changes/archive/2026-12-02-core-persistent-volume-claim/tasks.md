# core.persistentVolumeClaim 任务

## 实施

- [x] T1 `templates/api-resources/Definitions/_ObjectMeta.tpl`：新增 PVC 受限模式与 PVC 全字段模式，保持其他资源身份行为不变；受限模式按 `_kind=PersistentVolumeClaim`、`_pkind=StatefulSetSpec` 判定，显式使用 `pvcAnnotations` 与 `pvcLabels`、只读取 `name` 并跳过 `namespace`、`generateName`；全字段模式排除控制键、`pvcAnnotations` / `pvcLabels` 及 `annotations` 并写回 `pvcAnnotations`；对应 `Decision: objectMeta PVC 受限模式`、`Decision: objectMeta PVC 全字段模式`。
- [x] T2 `templates/api-resources/Core/_PersistentVolumeClaim.tpl`：将入口判断改为仅 `_kind=StatefulSetSpec` 走父模板、其余值走顶层，并将 metadata 处理改为读取 map、父模板注入 `_kind=PersistentVolumeClaim` 与 `_pkind=StatefulSetSpec`、顶层注入 `_kind=PersistentVolumeClaim` 并移除 `_pkind` 后委托 `definitions.objectMeta`；对应 `Decision: 使用 _kind 选择双入口`、`Decision: metadata 统一委托 objectMeta`、`Decision: 控制键注入`、`Decision: 固定资源身份与 spec 委托`、`Decision: 统一失败前缀`。
- [x] T3 `templates/api-resources/Apps/_StatefulSetSpec.tpl`：在 `volumeClaimTemplates` 逐项调用前直接设置 `_kind=StatefulSetSpec` 并更新契约注释；对应 `Decision: StatefulSet 调用方注入父级身份`。

## 验证

- [x] V1 `/tmp/sd-kube-chart/` objectMeta 受限模式：直接调用 `definitions.objectMeta`，`_kind=PersistentVolumeClaim`、`_pkind=StatefulSetSpec`，metadata 含 `pvcAnnotations`、`pvcLabels`、`name` 与被忽略的 `annotations`、`labels`、`namespace`、`generateName`、`fullname`、`finalizers`；预期只输出 `annotations`（来自 `pvcAnnotations`）、`labels`（来自 `pvcLabels`）、`name`。
- [x] V2 `/tmp/sd-kube-chart/` objectMeta 全字段模式：直接调用 `definitions.objectMeta`，`_kind=PersistentVolumeClaim` 且无 `_pkind`，metadata 含 `pvcAnnotations`、`annotations`、`pvcLabels`、`name`、`namespace`、`finalizers`；预期 `pvcAnnotations` 输出为 `annotations`，输入 `annotations` 被忽略，`pvcLabels` 不输出，其余字段保留。
- [x] V3 `/tmp/sd-kube-chart/` objectMeta 回归：以 `_kind=Deployment`、`PodTemplateSpec`、`PersistentVolumeClaimTemplate` 等既有身份调用，预期输出与变更前一致。
- [x] V4 `/tmp/sd-kube-chart/` 父模板核心调用：`_kind=StatefulSetSpec`，metadata 含 `pvcAnnotations`、`pvcLabels`、`name`，`spec` 仅含合法 `accessModes`；预期只输出 `metadata` 与 `spec`，不含 `apiVersion`、`kind`。
- [x] V5 `/tmp/sd-kube-chart/` 顶层核心调用：`_kind` 缺失或为非 `StatefulSetSpec` 的其他值，输入错误 `apiVersion`/`kind`，metadata 含 `pvcAnnotations`、`name`、`namespace`、`labels`、`finalizers`；预期固定输出 `apiVersion: v1` 与 `kind: PersistentVolumeClaim`，并完整保留 metadata 与 `spec`。
- [x] V6 `/tmp/sd-kube-chart/` 关键失败：覆盖 `metadata` 非 map、父模板 `name` 缺失、`pvcAnnotations`/`pvcLabels` 非 map 或含非 string 值、`spec` 缺失/空 map/非 map/仅含未识别字段；预期全部中断并包含对应字段路径。
- [x] V7 `/tmp/sd-kube-chart/` 集成有效：通过 `apps.statefulSetSpec` 的 `volumeClaimTemplates` 提供完整 PVC 元素；预期渲染出数组元素，且真实调用 `core.persistentVolumeClaim` 与 `definitions.objectMeta` 成功。
