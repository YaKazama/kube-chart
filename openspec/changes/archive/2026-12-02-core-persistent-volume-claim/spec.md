---
updated_at: "2026-12-02T04:14:00Z"
---

# core.persistentVolumeClaim 规格

## Purpose

为 Kubernetes `core/v1` `PersistentVolumeClaim` 提供双入口渲染：作为 `apps.statefulSetSpec.volumeClaimTemplates` 数组元素，或作为顶层独立资源。

## ADDED Requirements

### Requirement: 入口判定

系统 MUST 支持父模板嵌入形态与顶层资源形态。父模板嵌入形态由 `apps.statefulSetSpec` 的 `volumeClaimTemplates` 调用触发；其他调用 MUST 默认使用顶层资源形态，且 MUST NOT 要求调用方提供额外入口标识或因缺少入口标识而中断。两种形态的输出 MUST 为可被 Helm 解析的 YAML。

#### Scenario: 父模板嵌入形态

- **WHEN** 系统由 `apps.statefulSetSpec` 调用
- **THEN** 按父模板嵌入形态渲染，且不输出 `apiVersion` 与 `kind`

#### Scenario: 顶层资源形态

- **WHEN** 系统被直接调用且未触发父模板嵌入形态
- **THEN** 按顶层资源形态渲染，并输出 `apiVersion` 与 `kind`

### Requirement: 父模板嵌入形态

系统 MUST 在父模板嵌入形态只按 `metadata`、`spec` 顺序输出这两个字段，且不输出 `apiVersion`、`kind`、`status` 或其他资源字段。

`metadata` MUST 委托 `definitions.objectMeta` 的 PVC 受限模式渲染；系统 MUST NOT 在核心模板内手工过滤或拼接 metadata 字段。PVC 受限模式 MUST 只输出以下字段，其他元数据字段 MUST 静默忽略；非空字段按 `annotations`、`labels`、`name` 顺序输出：

- `annotations`（object<string,string>，可选）：唯一来源为输入 `pvcAnnotations`，输出键名为 `annotations`；值必须为 string，否则中断；输入 `annotations` MUST 忽略。
- `labels`（object<string,string>，可选）：唯一来源为输入 `pvcLabels`；缺失或为空时由既有标签缺省语义回退为 `name` 标签；值必须为 string，否则中断；输入 `labels` MUST 忽略。
- `name`（string，必填）：缺失、为空或不符合 `base.name` 名称规则时 MUST 中断；MUST NOT 回退到 `fullname`；不输出 `generateName`、`namespace` 等其他字段。

`spec` MUST 必填；缺失、`null`、空 map 或委托 `core.persistentVolumeClaimSpec` 后无有效输出时 MUST 中断。

#### Scenario: 受限元数据渲染

- **WHEN** `metadata` 同时包含 `pvcAnnotations`、`pvcLabels`、`name`、`annotations`、`labels`、`namespace`、`generateName` 与 `finalizers`
- **THEN** 输出仅包含 `annotations`、`labels`、`name`
- **AND** `annotations` 值来自 `pvcAnnotations`，`labels` 值来自 `pvcLabels`，输入的 `annotations` 与 `labels` 被忽略
- **AND** 输出顺序为 `metadata`、`spec`

#### Scenario: 名称缺失

- **WHEN** `metadata` 缺失、为空，或 `name` 缺失、为空
- **THEN** 渲染中断

#### Scenario: 元数据子字段类型非法

- **WHEN** `pvcAnnotations` 或 `pvcLabels` 不是 map，或其值不是 string
- **THEN** 渲染中断

#### Scenario: spec 缺失

- **WHEN** `spec` 缺失、为 `null` 或空 map
- **THEN** 渲染中断，错误信息包含 `[core.persistentVolumeClaim]` 与 `spec`

#### Scenario: spec 无有效字段

- **WHEN** `spec` 仅包含 `core.persistentVolumeClaimSpec` 不识别的字段
- **THEN** 渲染中断

### Requirement: 顶层资源形态

系统 MUST 在顶层资源形态按 `apiVersion`、`kind`、`metadata`、`spec` 顺序输出完整 `PersistentVolumeClaim` 资源。

`apiVersion` MUST 固定为 `v1`，`kind` MUST 固定为 `PersistentVolumeClaim`；输入 map 中的 `apiVersion` 与 `kind` MUST NOT 影响输出值。

`metadata` MUST 委托 `definitions.objectMeta` 的全字段模式渲染；系统 MUST NOT 依赖调用方提供入口标识。`metadata` 可选；缺失、`null` 或空 map 时 MUST 省略该字段。非空时全字段模式 MUST 完整保留原生 `metadata` 的所有字段，不做字段白名单、名称校验或默认标签；`pvcAnnotations` MUST 输出为 `annotations`，输入中的 `annotations` MUST 忽略，内部控制字段 MUST NOT 输出。

`spec` MUST 必填；缺失、`null`、空 map 或委托 `core.persistentVolumeClaimSpec` 后无有效输出时 MUST 中断。

#### Scenario: 完整顶层资源

- **WHEN** 系统按顶层资源形态渲染，且输入包含 `metadata` 与合法 `spec`
- **THEN** 输出 `apiVersion: v1`、`kind: PersistentVolumeClaim`、完整 `metadata` 与 `spec`

#### Scenario: 固定资源身份

- **WHEN** 输入中的 `apiVersion` 或 `kind` 缺失或为其他值
- **THEN** 输出仍为 `apiVersion: v1` 与 `kind: PersistentVolumeClaim`

#### Scenario: 元数据全字段透传

- **WHEN** `metadata` 包含 `name`、`namespace`、`labels`、`finalizers`、`ownerReferences` 或任意其他原生字段
- **THEN** 这些字段全部保留在输出中
- **AND** `pvcAnnotations` 输出为 `annotations`，输入的 `annotations` 被忽略

#### Scenario: 顶层 spec 缺失

- **WHEN** `spec` 缺失、为 `null` 或空 map
- **THEN** 渲染中断，错误信息包含 `[core.persistentVolumeClaim]` 与 `spec`

### Requirement: objectMeta PVC 元数据模式

`definitions.objectMeta` MUST 新增 PVC 受限模式与 PVC 全字段模式，并 MUST 保持其他资源身份的输出行为不变。

- PVC 受限模式：只输出 `annotations`、`labels`、`name`。`annotations` 唯一来源为 `pvcAnnotations` 并输出为 `annotations`；`labels` 唯一来源为 `pvcLabels`；`name` 必填且只读取 `name`；其他字段 MUST 忽略，包括 `annotations`、`labels`、`generateName`、`namespace`、`finalizers` 与 `ownerReferences`。
- PVC 全字段模式：完整保留其他原生 metadata 字段，`pvcAnnotations` 输出为 `annotations`，输入中的 `annotations` MUST 忽略，内部控制字段与 PVC 专用标签键 MUST NOT 输出。

PVC 模式的选择由 design 定义的内部控制信息决定；spec 不约束具体键名与取值。

#### Scenario: 受限模式

- **WHEN** `definitions.objectMeta` 以 PVC 受限模式调用，且提供合法 `pvcAnnotations`、`pvcLabels`、`name`
- **THEN** 只输出 `annotations`、`labels`、`name`

#### Scenario: 全字段模式

- **WHEN** `definitions.objectMeta` 以 PVC 全字段模式调用，且提供完整原生 metadata
- **THEN** `pvcAnnotations` 输出为 `annotations`，其余字段原样保留

#### Scenario: 其他资源身份

- **WHEN** `definitions.objectMeta` 收到非 PVC 的既有资源身份
- **THEN** 输出行为与本 change 前一致

### Requirement: StatefulSet 调用集成

`apps.statefulSetSpec` MUST 在渲染 `volumeClaimTemplates` 每个元素时以父模板嵌入形态调用 `core.persistentVolumeClaim`。

#### Scenario: volumeClaimTemplates 元素渲染

- **WHEN** `apps.statefulSetSpec` 的 `volumeClaimTemplates` 包含合法 PVC 元素
- **THEN** 输出包含对应数组元素，且该元素不包含 `apiVersion` 与 `kind`

### Requirement: spec 委托

两种形态的 `spec` MUST 以原生 `PersistentVolumeClaimSpec` map 委托 `core.persistentVolumeClaimSpec` 渲染；子模板返回非法 YAML 或空输出时 MUST 中断。系统 MUST NOT 在本模板内重复实现 `PersistentVolumeClaimSpec` 字段的取值、枚举或渲染规则。

#### Scenario: 子模板渲染成功

- **WHEN** `spec` 为合法 `PersistentVolumeClaimSpec` map
- **THEN** 输出该子模板生成的 `spec` 字段片段

#### Scenario: 子模板无有效输出

- **WHEN** `core.persistentVolumeClaimSpec` 返回空输出
- **THEN** 渲染中断

## 非目标

- 不输出 `status`，不处理 `PersistentVolumeClaimStatus` 或 `PersistentVolumeClaimList`。
- 不修改 `core.persistentVolumeClaimSpec` 的字段行为。
- 不改变 `definitions.objectMeta` 对其他资源身份的输出行为。
- 不改变 `apps.statefulSetSpec` 除 `volumeClaimTemplates` 调用上下文外的字段行为。
- 不在本 change 修改 values、Schema、README、`docs/` 或稳定样例。
