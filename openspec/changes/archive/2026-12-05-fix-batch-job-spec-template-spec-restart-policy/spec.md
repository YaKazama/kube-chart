---
updated_at: "2026-12-04T18:59:30Z"
---

# batch.jobSpec.template.spec.restartPolicy 收窄规格

## Purpose

引入内部私有控制键 `_rkind`，由顶层资源模板记录自身资源 kind；`core.podSpec` 据此按 Job 语义收窄 `restartPolicy` 并默认 `Never`，`definitions.objectMeta` 据此区分 PVC 的嵌入与顶层形态，并保留 `_pkind` 作为父级身份旧键。

## ADDED Requirements

### Requirement: `_rkind` 顶层设置

系统 MUST 由顶层资源模板显式设置 `_rkind`，值等于该模板固定输出的 `kind`。

- 必须在下列模板中设置：`batch.cronJob`、`apps.deployment`、`apps.daemonSet`、`apps.replicaSet`、`apps.statefulSet`、`apiregistration.apiService`、`core.persistentVolumeClaim`。
- `core.persistentVolumeClaim` MUST 仅在顶层形态设置 `_rkind=PersistentVolumeClaim`；被 StatefulSet 嵌入时 MUST 保留入参 `_rkind=StatefulSet`。
- `_rkind` MUST 按字面键读取，MUST NOT 参与别名识别。
- `_rkind` MUST NOT 出现在任何输出中。

#### Scenario: 顶层资源设置 `_rkind`

- **WHEN** 渲染上述任一顶层模板
- **THEN** 其上下文中的 `_rkind` 等于该模板的 `kind`

#### Scenario: PVC 顶层形态

- **WHEN** 直接调用 `core.persistentVolumeClaim`
- **THEN** `_rkind` 为 `PersistentVolumeClaim`

#### Scenario: PVC 嵌入形态

- **WHEN** `core.persistentVolumeClaim` 收到 `_rkind=StatefulSet`
- **THEN** 该值保持不变

#### Scenario: 不输出控制键

- **WHEN** 任一有效输入渲染成功
- **THEN** 输出不含 `_rkind`

#### Scenario: APIService 路径设置 `_rkind` 不影响既有行为

- **WHEN** 渲染 `apiregistration.apiService` 且名称为 RFC1035 合法值
- **THEN** metadata 按 `_kind=APIService` 身份渲染，且输出不含 `_rkind`

#### Scenario: APIService 名称既有校验缺陷不在本 change 范围

- **WHEN** `apiregistration.apiService` 的名称含点号（如 `v1.metrics.k8s.io`）
- **THEN** 仍按既有 `base.labels` → `base.name` 的 RFC1035 校验中断，该行为在改造前已存在，本 change 不改变也不修复

### Requirement: PVC 形态身份改用 `_rkind`

系统 MUST 用 `_kind` 与 `_rkind` 的组合判定 PVC 形态，并 MUST 保留 `_pkind` 作为父级身份旧键。

- `apps.statefulSetSpec` 的 `volumeClaimTemplates` MUST 在 `range` 外读取一次上层 `_rkind`，再向每个元素注入同一取值；MUST NOT 再注入 `_kind=StatefulSetSpec`。
- `core.persistentVolumeClaim` MUST 以 `_rkind == "StatefulSet"` 判定嵌入形态。
- `core.persistentVolumeClaim` MUST 向 `definitions.objectMeta` 的上下文注入 `_kind=PersistentVolumeClaim` 与当前 `_rkind`，并 MUST 移除用户数据中可能存在的 `_pkind`。
- `definitions.objectMeta` MUST 继续读取 `_pkind`，有效资源身份 MUST 取 `coalesce _pkind _kind`。
- `definitions.objectMeta` MUST 以 `_kind == "PersistentVolumeClaim"` 与 `_rkind`、`_pkind` 组合区分两种模式：
  - `_pkind == "StatefulSetSpec"` 或 `_rkind == "StatefulSet"` MUST 为受限模式。
  - `_pkind` 为空且 `_rkind` 为空或为 `PersistentVolumeClaim` MUST 为全字段模式。
- `definitions.objectMeta` 全字段模式的 `omit` 列表 MUST 同时包含 `_kind`、`_pkind` 与 `_rkind`。

#### Scenario: StatefulSet 的卷模板走受限模式

- **WHEN** StatefulSet 提供 `volumeClaimTemplates`
- **THEN** 每个元素以受限模式渲染，`pvcAnnotations` 输出为 `annotations`、`pvcLabels` 输出为 `labels`、`name` 输出，且不含 `apiVersion` 与 `kind`

#### Scenario: 旧键 `_pkind` 仍被识别

- **WHEN** `definitions.objectMeta` 收到 `_kind=PersistentVolumeClaim` 且 `_pkind=StatefulSetSpec`、无 `_rkind`
- **THEN** 仍按受限模式渲染，`pvcLabels` 合并进 `labels`

#### Scenario: 旧键缺失时按全字段模式

- **WHEN** `definitions.objectMeta` 收到 `_kind=PersistentVolumeClaim` 且 `_pkind`、`_rkind` 均为空
- **THEN** 按全字段模式渲染

#### Scenario: 用户数据中的 `_pkind` 不改变 PVC 形态

- **WHEN** 顶层 PVC 的 `metadata` 含 `_pkind=StatefulSetSpec`
- **THEN** 仍按全字段模式渲染，且输出不含 `_pkind`

#### Scenario: 顶层 PVC 走全字段模式

- **WHEN** 直接调用 `core.persistentVolumeClaim`
- **THEN** 以全字段模式渲染，`pvcAnnotations` 输出为 `annotations`、`pvcLabels` 被丢弃，且含 `apiVersion: v1` 与 `kind: PersistentVolumeClaim`

#### Scenario: 卷模板元素不继承上下文 `_rkind`

- **WHEN** `volumeClaimTemplates` 的元素仅由用户数据提供
- **THEN** 元素级注入使该元素仍判定为受限模式

#### Scenario: 控制键不进入输出

- **WHEN** 任一 PVC 路径渲染成功
- **THEN** 输出不含 `_kind`、`_rkind` 与 `_pkind`

### Requirement: `restartPolicy` 允许值随 `_rkind` 收窄

系统 MUST 按 `_rkind` 决定 `core.podSpec` 中 `restartPolicy` 的允许值。

- 依据官方 `JobSpec.template` 描述：`The only allowed template.spec.restartPolicy values are "Never" or "OnFailure".`
- `_rkind` 属于 `Job` 或 `CronJob` 时，允许值 MUST 仅为 `Never`、`OnFailure`。
- 其他取值或缺失时，允许值 MUST 保持 `Always`、`Never`、`OnFailure`。
- 输入 MUST 继续按大小写不敏感归一化为官方拼写。
- 取值不在当前允许值内时 MUST 中断渲染，失败消息 MUST 给出当前允许值。

#### Scenario: Job 身份接受 Never 与 OnFailure

- **WHEN** `_rkind` 为 `CronJob` 且 `restartPolicy` 为 `Never` 或 `OnFailure`
- **THEN** 渲染成功并输出对应官方拼写

#### Scenario: Job 身份拒绝 Always

- **WHEN** `_rkind` 为 `CronJob` 或 `Job` 且 `restartPolicy` 为 `Always` 或 `always`
- **THEN** 渲染中断，失败消息含 `Never` 与 `OnFailure`

#### Scenario: 非 Job 身份接受 Always

- **WHEN** `_rkind` 既非 `Job` 也非 `CronJob` 且 `restartPolicy` 为 `Always`
- **THEN** 渲染成功并输出 `Always`

#### Scenario: 无 `_rkind` 时保持原行为

- **WHEN** 上下文不含 `_rkind` 且 `restartPolicy` 为 `Always`
- **THEN** 渲染成功

#### Scenario: 非 Job 身份拒绝未知值

- **WHEN** `_rkind` 既非 `Job` 也非 `CronJob` 且 `restartPolicy` 为 `Sometimes`
- **THEN** 渲染中断，失败消息含 `Always`、`Never`、`OnFailure`

### Requirement: `restartPolicy` 兜底值

系统 MUST 在 Job 身份下为 `restartPolicy` 提供兜底值。

- `_rkind` 属于 `Job` 或 `CronJob` 且 `restartPolicy` 缺失、为 `null`、为空字符串或只含空白时，MUST 输出 `Never`。
- `_rkind` 不属于 `Job` 或 `CronJob` 且 `restartPolicy` 缺失或为 `null` 时，MUST NOT 输出该字段。
- 兜底 MUST NOT 覆盖显式提供的合法取值。

#### Scenario: CronJob 缺省输出 Never

- **WHEN** `_rkind` 为 `CronJob` 且未提供 `restartPolicy`
- **THEN** 输出 `restartPolicy: Never`

#### Scenario: Job 缺省输出 Never

- **WHEN** `_rkind` 为 `Job` 且未提供 `restartPolicy`
- **THEN** 输出 `restartPolicy: Never`

#### Scenario: Job 显式空值输出 Never

- **WHEN** `_rkind` 为 `CronJob` 且 `restartPolicy` 为 `null`、`""` 或只含空白
- **THEN** 输出 `Never`

#### Scenario: Job 显式合法值不被覆盖

- **WHEN** `_rkind` 为 `CronJob` 且 `restartPolicy` 为 `OnFailure`
- **THEN** 输出 `OnFailure`，不出现 `Never`

#### Scenario: 非 Job 缺省不输出

- **WHEN** `_rkind` 为 `Deployment` 且未提供 `restartPolicy`
- **THEN** 输出不含 `restartPolicy`

### Requirement: 既有 metadata 行为不变

系统 MUST 保持三层 metadata 与所有 PVC 形态的输出与改造前一致。

- CronJob 的顶层、`jobTemplate.metadata`、`template.metadata` MUST 分别按 `CronJob`、`JobTemplateSpec`、`PodTemplateSpec` 身份渲染。
- `jobAnnotations`、`jobLabels`、`podAnnotations`、`podLabels` MUST 输出到各自对应的 metadata。
- 嵌套模板的 `name` 与 `namespace` MUST 继续被抑制。
- `definitions.ephemeralVolumeSource` → `definitions.persistentVolumeClaimTemplate` 路径 MUST 保持不变，无需注入 `_rkind`。

#### Scenario: CronJob 三层 metadata

- **WHEN** CronJob 提供 `jobAnnotations`、`jobLabels`、`podAnnotations`、`podLabels`
- **THEN** 顶层、`jobTemplate.metadata`、`template.metadata` 各取对应来源，`name` 与 `namespace` 仅在顶层输出

#### Scenario: 临时卷模板

- **WHEN** `definitions.ephemeralVolumeSource` 提供 `volumeClaimTemplate`
- **THEN** 其 metadata 按 `PersistentVolumeClaimTemplate` 渲染，`name` 与 `namespace` 被抑制

## 非目标

- 不改变 `definitions.objectMeta` 除 PVC 形态判定、有效身份取值与 `omit` 列表外的任何行为。
- 不实现 Job 模板的其他字段限制。
- 不为非 Job 路径的 `restartPolicy` 引入默认值。
- 不重构 `_kind` 的既有用法。
- 不移除 `_pkind`；该键保留为 `definitions.objectMeta` 的父级身份旧键。
- 不改变 `core.podSpec` 中 `restartPolicy` 的字段输出顺序。
