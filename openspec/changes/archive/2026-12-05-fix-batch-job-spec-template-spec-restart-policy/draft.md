---
change-id: fix-batch-job-spec-template-spec-restart-policy
updated_at: "2026-12-04T18:49:48Z"
---

# batch.jobSpec.template.spec.restartPolicy 收窄

## 目标

- 新增内部私有控制键 `_rkind`，由顶层资源模板显式设置自身资源 kind；`core.podSpec` 据此按 Job 语义收窄 `restartPolicy` 的允许值并给出 `Never` 兜底；`definitions.objectMeta` 据此区分 PVC 的嵌入式与顶层形态，同时保留 `_pkind` 作为父级身份旧键。

## 需求

- `_rkind` MUST 由顶层资源模板显式设置，值等于该模板固定输出的 `kind`。
- 需要设置的顶层模板 MUST 为：`batch.cronJob`、`apps.deployment`、`apps.daemonSet`、`apps.replicaSet`、`apps.statefulSet`、`apiregistration.apiService`、`core.persistentVolumeClaim`。
- `core.persistentVolumeClaim` MUST 仅在顶层形态把 `_rkind` 解析为 `PersistentVolumeClaim`，被 StatefulSet 嵌入时 MUST 保留 `_rkind=StatefulSet`。
- `apps.statefulSetSpec` 的 `volumeClaimTemplates` MUST 在 `range` 外读取一次上层 `_rkind`，再向每个元素注入同一取值；MUST NOT 再注入 `_kind=StatefulSetSpec`。
- `core.persistentVolumeClaim` MUST 以 `_rkind == "StatefulSet"` 判定嵌入形态。
- `core.persistentVolumeClaim` MUST 向 `definitions.objectMeta` 的上下文注入 `_kind=PersistentVolumeClaim` 与 `_rkind`，并 MUST 移除用户数据中可能存在的 `_pkind`。
- `definitions.objectMeta` MUST 继续读取 `_pkind`，有效身份 MUST 取 `coalesce _pkind _kind`。
- `definitions.objectMeta` MUST 以 `_kind == "PersistentVolumeClaim"` 与 `_rkind`、`_pkind` 组合区分两种 PVC 形态：
  - `_pkind == "StatefulSetSpec"` 或 `_rkind == "StatefulSet"` MUST 判定为受限模式。
  - `_pkind` 为空且 `_rkind` 为空或为 `PersistentVolumeClaim` MUST 判定为全字段模式。
- `core.podSpec` MUST 以 `_rkind` 是否属于 `Job`、`CronJob` 判定 Job 身份。
- 依据官方 `JobSpec.template` 描述重置 `core.podSpec` 中 `restartPolicy` 的 `$allows`：`The only allowed template.spec.restartPolicy values are "Never" or "OnFailure".`
- Job 身份下 `$allows` MUST 为 `Never`、`OnFailure`；其他调用方 MUST 保持 `Always`、`Never`、`OnFailure`。
- Job 身份下 `restartPolicy` 缺失、为 `null`、为空字符串或只含空白时 MUST 输出兜底值 `Never`。
- 其他调用方 `restartPolicy` 缺失时 MUST NOT 输出该字段。
- `restartPolicy` 输入 MUST 继续按大小写不敏感归一化为官方拼写。
- Job 身份下 `restartPolicy: Always` MUST 中断渲染，失败消息 MUST 给出 `Never`、`OnFailure`。
- `_rkind` MUST 按字面键读取且 MUST NOT 参与别名识别，MUST NOT 出现在任何输出中。

## 期望输入格式

- 不改变任何模板的入参形态；`_rkind` 是模板间内部传递的控制键，不作为用户输入契约。

## 约束

- `_rkind` 与 `_pkind` 并存：`_pkind` 保留为 `definitions.objectMeta` 的父级身份旧键，`core.persistentVolumeClaim` 不再写入该键。
- `_rkind` 与 `_kind` 语义互不替代：`_kind` 继续表示当前结构化身份（`PodTemplateSpec`、`JobTemplateSpec`、`PersistentVolumeClaim`、`PersistentVolumeClaimTemplate` 等）。
- `definitions.objectMeta` 的全字段模式 MUST 在 `omit` 列表中同时包含 `_kind`、`_pkind` 与 `_rkind`。
- 已实测：`_rkind` 与 `_kind` 分属不同键，三层 metadata（顶层、`jobTemplate.metadata`、`template.metadata`）的 `annotations`、`labels`、`name`、`namespace` 行为与本改造前逐项一致。
- 已实测：`volumeClaimTemplates` 的元素是从 `.volumeClaimTemplates` 反序列化出的独立 map，不继承上下文中的 `_rkind`；因此 `apps.statefulSetSpec` 的元素级注入必须保留，取值上提到 `range` 外读取一次。
- 已实测：移除 `_pkind` 读取会让旧传参 `_kind=PersistentVolumeClaim` + `_pkind=StatefulSetSpec` 退化为全字段模式，受限模式丢失 `pvcLabels` 合并、全字段模式多出由 `name` 派生的 `labels` 项，与基线不符；故保留读取。
- 已实测：`definitions.persistentVolumeClaimTemplate` 无需注入 `_rkind`，其 `_kind=PersistentVolumeClaimTemplate` 已能被 `definitions.objectMeta` 的 `$isPvcTemplate` 识别。
- 不修改其他资源模板的 `restartPolicy` 行为：Deployment、DaemonSet、ReplicaSet、StatefulSet 与独立 PodSpec 仍允许 `Always`，且不获得默认值。

## 非目标

- 不改变 `definitions.objectMeta` 除 PVC 形态判定、有效身份取值与 `omit` 列表外的任何行为。
- 不实现 Job 模板的其他字段限制。
- 不为非 Job 路径的 `restartPolicy` 引入默认值。
- 不重构 `_kind` 的既有用法。
- 不移除 `_pkind` 读取。
- 不修复 `apiregistration.apiService` 名称在 `base.labels` → `base.name` 处的 RFC1035 预存校验缺陷。

## 验收

- CronJob 路径下 `restartPolicy` 为 `Never`、`OnFailure`、`onfailure` 时渲染成功并输出官方拼写。
- CronJob 路径下 `restartPolicy` 为 `Always`、`always` 时中断渲染并给出 `Never`、`OnFailure`。
- CronJob 路径下未提供 `restartPolicy`、为 `null`、为 `""` 或只含空白时均输出 `restartPolicy: Never`。
- Deployment、DaemonSet、ReplicaSet、StatefulSet 路径下 `restartPolicy` 为 `Always` 时仍渲染成功，未提供时不输出。
- 无 `_rkind` 时直接调用 `core.podSpec`，`Always` 仍渲染成功，未提供时不输出。
- CronJob 三层 metadata 输出与改造前逐项一致：`jobAnnotations`、`jobLabels`、`podAnnotations`、`podLabels` 各归其位，`name` 与 `namespace` 仍被抑制。
- StatefulSet 的 `volumeClaimTemplates` 元素输出与改造前逐项一致：`pvcAnnotations` 输出为 `annotations`、`pvcLabels` 输出为 `labels`、`name` 输出、`namespace` 不输出，且不含 `apiVersion` 与 `kind`。
- 顶层 PVC 输出与改造前逐项一致：`pvcAnnotations` 输出为 `annotations`，`pvcLabels` 被丢弃，`name` 输出，`namespace` 不输出，且含 `apiVersion: v1` 与 `kind: PersistentVolumeClaim`。
- `definitions.ephemeralVolumeSource` → `definitions.persistentVolumeClaimTemplate` 路径输出与改造前一致。
- 任一成功输出均不含 `_rkind` 与 `_pkind`；`core.persistentVolumeClaim` 不再写入 `_pkind`。
- `definitions.objectMeta` 收到旧传参 `_kind=PersistentVolumeClaim` + `_pkind=StatefulSetSpec` 时仍按受限模式输出。
- 顶层 PVC 的 `metadata` 携带 `_pkind` 时仍按全字段模式输出。

## 开放问题

- 无。
