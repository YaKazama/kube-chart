---
updated_at: "2026-12-01T14:53:06Z"
---

# apps.statefulSet规格

## Purpose

提供 `apps/v1` StatefulSet 的资源渲染能力，复用既有 selector、PodTemplateSpec、标签、整数与枚举处理契约，并支持 `ordinals`、PVC 保留策略与更新策略的 map 或标量简写入参。

## ADDED Requirements

### Requirement: StatefulSet 资源封装

系统 MUST 通过 `apps.statefulSet` 在根上下文上渲染 `apps/v1` StatefulSet，固定输出 `apiVersion` 与 `kind`，并按官方字段顺序输出非空 `metadata` 与 `spec`；不输出 `status`、文档分隔符或其他资源。

#### Scenario: 渲染完整资源

- **WHEN** 上下文包含合法的对象元数据与 StatefulSetSpec 字段
- **THEN** 输出 `apiVersion: "apps/v1"`、`kind: "StatefulSet"`、`metadata` 与 `spec`

### Requirement: StatefulSetSpec 必填字段

系统 MUST 要求 `apps.statefulSetSpec` 的 `selector`、`template` 与 `serviceName` 存在且非空；`selector` MUST 复用既有标签选择器能力并以用户标签左优合并基础标签，`template` MUST 复用既有 PodTemplateSpec 能力。

#### Scenario: selector 合并基础标签

- **WHEN** `selector.matchLabels` 与基础标签同时存在
- **THEN** 输出的 `selector.matchLabels` 包含基础标签，且用户同名标签覆盖基础标签

#### Scenario: 必填字段缺失

- **WHEN** `selector`、`template` 或 `serviceName` 缺失、为 null 或为空
- **THEN** 渲染中断，错误信息包含模板名与对应字段路径

### Requirement: 副本数

系统 MUST 接受大于等于 0 且不超过 2147483647 的 `replicas` 整数；缺失时不输出该字段，显式 0 MUST 渲染为 `replicas: 0`；负值、小数或非整数输入 MUST 中断。

#### Scenario: 显式 0

- **WHEN** `replicas` 为 0
- **THEN** 输出 `replicas: 0`

#### Scenario: 负值

- **WHEN** `replicas` 为 -1
- **THEN** 渲染中断，错误信息包含模板名与合法范围

### Requirement: ordinals

系统 MUST 接受 `ordinals` 为原生 map 或 integer。map 形态只识别 `start` 键；integer 形态 MUST 等价于 `start`，并与含相同 `start` 值的 map 形态渲染为等价结果。`start` MUST 为大于等于 0 且不超过 2147483647 的整数；`start` 大于有效副本数时 MUST 中断，有效副本数取 `replicas`，`replicas` 缺失时取官方默认值 1。integer 形态为 0 时不渲染 `ordinals`；map 形态 `start: 0` MUST 渲染为 `ordinals.start: 0`。

#### Scenario: integer 形态

- **WHEN** `ordinals` 为 2 且 `replicas` 为 3
- **THEN** 输出 `ordinals.start: 2`

#### Scenario: map 形态显式 0

- **WHEN** `ordinals` 为 `{start: 0}`
- **THEN** 输出 `ordinals.start: 0`

#### Scenario: integer 形态 0

- **WHEN** `ordinals` 为 0
- **THEN** 不输出 `ordinals`

#### Scenario: start 超出副本数

- **WHEN** `ordinals` 为 4 且 `replicas` 为 3
- **THEN** 渲染中断，错误信息包含模板名与 `ordinals`

#### Scenario: replicas 缺失时的上限

- **WHEN** `ordinals` 为 2 且未提供 `replicas`
- **THEN** 渲染中断，错误信息包含模板名与 `ordinals`

### Requirement: PVC 保留策略

系统 MUST 接受 `persistentVolumeClaimRetentionPolicy` 为原生 map 或 string。string 形态按 `[whenDeleted][ whenScaled]` 的位置顺序捕获，两段均可省略且可用空引号占位；`whenDeleted` 与 `whenScaled` 枚举值均为 `Retain`、`Delete`，校验大小写不敏感并归一化为官方拼写，非字符串取值 MUST 中断。两段均未提供或均为空时 MUST 省略该字段。

#### Scenario: string 形态同时指定

- **WHEN** `persistentVolumeClaimRetentionPolicy` 为 `Retain Delete`
- **THEN** 输出 `persistentVolumeClaimRetentionPolicy.whenDeleted: "Retain"` 与 `persistentVolumeClaimRetentionPolicy.whenScaled: "Delete"`

#### Scenario: map 形态只指定 whenScaled

- **WHEN** `persistentVolumeClaimRetentionPolicy` 为 `{whenScaled: delete}`
- **THEN** 输出 `persistentVolumeClaimRetentionPolicy.whenScaled: "Delete"`，不输出 `whenDeleted`

#### Scenario: 非法枚举

- **WHEN** `persistentVolumeClaimRetentionPolicy` 为 `{whenDeleted: Archive}`
- **THEN** 渲染中断，错误信息包含模板名与合法枚举范围

### Requirement: podManagementPolicy

系统 MUST 只接受 `OrderedReady` 与 `Parallel`，校验大小写不敏感并归一化为官方拼写；缺失时不输出该字段。

#### Scenario: 归一化枚举

- **WHEN** `podManagementPolicy` 为 `parallel`
- **THEN** 输出 `podManagementPolicy: "Parallel"`

#### Scenario: 非法枚举

- **WHEN** `podManagementPolicy` 为 `Random`
- **THEN** 渲染中断并给出合法枚举范围

### Requirement: 更新策略

系统 MUST 接受 `updateStrategy` 为原生 map 或 string。string 形态按 `<type>[ maxUnavailable][partition]` 的位置顺序捕获，可选段可用空引号占位；`type` 枚举为 `OnDelete` 与 `RollingUpdate`，校验大小写不敏感并归一化为官方拼写，缺失时不输出并由 API 采用默认值。`type` 为 `OnDelete` 时 MUST 不渲染 `rollingUpdate`；`rollingUpdate` 非 map 时 MUST 中断。`maxUnavailable` MUST 为数字或 0% 至 100% 的百分比且不得等价于 0；`partition` MUST 为大于等于 0 且不超过 2147483647 的整数，显式 0 MUST 渲染。

#### Scenario: string 形态滚动更新

- **WHEN** `updateStrategy` 为 `RollingUpdate 25% 2`
- **THEN** 输出 `type: "RollingUpdate"`、`rollingUpdate.maxUnavailable: "25%"` 与 `rollingUpdate.partition: 2`

#### Scenario: OnDelete 忽略滚动参数

- **WHEN** `updateStrategy` 为 `{type: OnDelete, rollingUpdate: {maxUnavailable: 1}}`
- **THEN** 只输出 `type: "OnDelete"`

#### Scenario: maxUnavailable 为 0

- **WHEN** `updateStrategy.rollingUpdate.maxUnavailable` 为 0 或 0%
- **THEN** 渲染中断并给出包含 `maxUnavailable` 的错误信息

#### Scenario: 非法 type

- **WHEN** `updateStrategy` 为 `{type: Recreate}`
- **THEN** 渲染中断，错误信息包含模板名与合法枚举范围

### Requirement: volumeClaimTemplates 占位

系统 MUST 将 `volumeClaimTemplates` 按 array 处理：空数组时省略该字段，非数组输入或非对象元素 MUST 中断。非空数组 MUST 逐项委托 `core.persistentVolumeClaim`；该子模板不在本 change 实现，因此非空数组当前 MUST 渲染失败。

#### Scenario: 空数组

- **WHEN** `volumeClaimTemplates` 为空数组
- **THEN** 不输出 `volumeClaimTemplates`

#### Scenario: 非空数组

- **WHEN** `volumeClaimTemplates` 包含一个对象元素
- **THEN** 渲染因 `core.persistentVolumeClaim` 未定义而失败

#### Scenario: 非数组输入

- **WHEN** `volumeClaimTemplates` 为 map
- **THEN** 渲染中断，错误信息包含模板名与必须为 array 的原因

### Requirement: 整数边界字段

系统 MUST 将 `minReadySeconds` 与 `revisionHistoryLimit` 接受为大于等于 0 且不超过 2147483647 的整数；`minReadySeconds` 为 0 或缺失时不输出，`revisionHistoryLimit` 显式 0 MUST 渲染。

#### Scenario: revisionHistoryLimit 显式 0

- **WHEN** `revisionHistoryLimit` 为 0
- **THEN** 输出 `revisionHistoryLimit: 0`

#### Scenario: minReadySeconds 显式 0

- **WHEN** `minReadySeconds` 为 0
- **THEN** 不输出 `minReadySeconds`

## 非目标

- 不实现 `core.persistentVolumeClaim`，不提供 `volumeClaimTemplates` 的可用渲染。
- 不输出 `status`。
- 不改动 Deployment、DaemonSet 或既有无状态工作负载行为。
- 不新增 values、Schema、README、`docs/` 或样例。
