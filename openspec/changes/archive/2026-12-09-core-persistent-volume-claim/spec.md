---
updated_at: "2026-12-09T06:14:18Z"
---

# 核心命名模板 core.persistentVolumeClaim 规格

## Purpose

为父 Chart 提供渲染单个 Kubernetes `core/v1 PersistentVolumeClaim` 资源的命名模板能力，并保留供 `apps.statefulSetSpec.volumeClaimTemplates` 使用的 PVC 模板嵌入渲染形态。

## ADDED Requirements

### Requirement: 命名模板标识与调用上下文

系统 MUST 提供命名模板 `core.persistentVolumeClaim`，以 `include` 传入的 `.` 作为唯一入参上下文，并返回顶层形态的单个 `core/v1 PersistentVolumeClaim` YAML 字符串或嵌入形态的字段片段。

#### Scenario: 标准调用方式

- **WHEN** 父 Chart 执行 `{{ include "core.persistentVolumeClaim" . }}`
- **THEN** 返回结果只包含一个 `PersistentVolumeClaim` 资源，不包含资源间文档分隔符

### Requirement: 入口形态判定

系统 MUST 以内部私有键 `_rkind` 判定入口形态：取值为 `StatefulSet` 时进入嵌入形态；其他取值或缺失时进入顶层形态。系统 MUST NOT 因 `_rkind` 缺失或为其他值而中断。

#### Scenario: 嵌入形态入口

- **WHEN** 上下文 `_rkind` 为 `StatefulSet`
- **THEN** 按嵌入形态渲染，不输出 `apiVersion` 与 `kind`

#### Scenario: 顶层形态入口

- **WHEN** 上下文 `_rkind` 缺失或为 `StatefulSet` 以外的值
- **THEN** 按顶层形态渲染，并输出 `apiVersion` 与 `kind`

### Requirement: 顶层输入形态

系统 MUST 在顶层形态把 `.` 作为扁平 map 使用，在 `.` 的顶层读取 `ObjectMeta` 字段与 `PersistentVolumeClaimSpec` 字段，MUST NOT 要求或读取 `metadata` 与 `spec` 子 map。

#### Scenario: 扁平字段并列

- **WHEN** 上下文同时提供 `name`、`labels`、`annotations` 与 `accessModes`、`resources`
- **THEN** `name`、`labels`、`annotations` 进入 `metadata`，`accessModes`、`resources` 进入 `spec`

#### Scenario: 嵌套 metadata 与 spec

- **WHEN** 顶层形态上下文只提供嵌套的 `metadata` 与 `spec` 子 map
- **THEN** 这两个子 map 不作为 `metadata` 与 `spec` 的输入来源，按未提供处理

### Requirement: 顶层资源标识与字段顺序

系统 MUST 在顶层形态按 `apiVersion`、`kind`、`metadata`、`spec` 的顺序输出，并 MUST 固定输出 `apiVersion: v1` 与 `kind: PersistentVolumeClaim`；上下文中的同名字段 MUST NOT 影响输出值。系统 MUST NOT 输出 `status`。

#### Scenario: 顶层标识固定

- **WHEN** 上下文提供 `apiVersion: apps/v1` 与 `kind: Deployment`
- **THEN** 输出仍包含 `apiVersion: v1` 与 `kind: PersistentVolumeClaim`

#### Scenario: 输入包含 status

- **WHEN** 上下文提供 `status`
- **THEN** 输出不包含 `status`

#### Scenario: 字段顺序

- **WHEN** 顶层形态渲染成功
- **THEN** 输出字段依次为 `apiVersion`、`kind`、`metadata`、`spec`

### Requirement: 顶层 metadata 渲染

系统 MUST 以顶层形态的 `.` 调用 `definitions.objectMeta` 渲染 `metadata`，并以此作为唯一的 metadata 来源。

系统 MUST 只输出 `annotations`、`generateName`、`labels`、`name`、`namespace` 这五个白名单字段；白名单外的 ObjectMeta 字段 MUST 静默忽略。白名单字段的取值、别名识别、校验与标签缺省 MUST 由 `definitions.objectMeta` 及其既定共享能力负责。

系统 MUST 以 `annotations` 作为顶层唯一的注解来源，MUST 在顶层静默忽略 `pvcAnnotations` 与 `pvcLabels`，且 MUST NOT 因这两个键出现而中断。名称 MUST 按 `fullname` 优先于 `name` 解析。`definitions.objectMeta` 返回空内容或非法 YAML 时 MUST 中断渲染。

#### Scenario: 白名单字段输出

- **WHEN** 上下文提供 `name`、`labels`、`annotations`、`namespace` 与 `accessModes`
- **THEN** 输出只包含 `annotations`、`labels`、`name`、`namespace`，且 `accessModes` 不出现在 `metadata` 中

#### Scenario: 注解来源为 annotations

- **WHEN** 上下文同时提供 `annotations` 与 `pvcAnnotations`
- **THEN** 输出 `metadata.annotations` 只包含 `annotations` 的内容，`pvcAnnotations` 不出现且不中断

#### Scenario: pvcLabels 顶层忽略

- **WHEN** 上下文同时提供 `labels` 与 `pvcLabels`
- **THEN** 输出 `metadata.labels` 只由 `labels` 与既定标签缺省规则决定，`pvcLabels` 不出现且不中断

#### Scenario: fullname 优先

- **WHEN** 上下文同时提供 `fullname` 与 `name`，且 `fullname` 非空
- **THEN** 输出 `metadata.name` 取自 `fullname`

#### Scenario: 名称缺失

- **WHEN** 上下文的 `name` 与 `fullname` 均缺失或为空
- **THEN** 渲染中断

#### Scenario: namespace 输出

- **WHEN** 上下文未提供 `namespace`
- **THEN** 输出 `metadata.namespace` 为 `default`

#### Scenario: metadata 白名单外字段

- **WHEN** 上下文提供 `finalizers` 或 `ownerReferences`
- **THEN** 输出 `metadata` 不包含这些字段

### Requirement: 顶层 spec 委托与必填

系统 MUST 以顶层形态的 `.` 调用 `core.persistentVolumeClaimSpec` 渲染 `spec`，并 MUST NOT 在本模板内实现 `PersistentVolumeClaimSpec` 字段的取值、枚举或渲染规则。

`core.persistentVolumeClaimSpec` 返回空内容或非法 YAML 时 MUST 中断渲染，错误信息 MUST 包含 `[core.persistentVolumeClaim]` 与 `spec`。

#### Scenario: spec 委托成功

- **WHEN** 上下文提供至少一个 `core.persistentVolumeClaimSpec` 识别的字段
- **THEN** 输出包含 `spec`，其内容为该子模板生成的字段片段

#### Scenario: spec 无有效输出

- **WHEN** `core.persistentVolumeClaimSpec` 返回空内容
- **THEN** 渲染中断，错误信息包含 `[core.persistentVolumeClaim]` 与 `spec`

### Requirement: 嵌入形态

系统 MUST 在嵌入形态保持嵌套输入：从 `metadata` 与 `spec` 子 map 读取，只输出 `metadata` 与 `spec` 两个字段，MUST NOT 输出 `apiVersion`、`kind` 或 `status`。

`metadata` MUST 以 `pvcAnnotations` 作为唯一注解来源并输出为 `annotations`，以 `pvcLabels` 作为唯一标签来源，名称 MUST 只读取 `name` 且 MUST NOT 回退 `fullname`，MUST NOT 输出 `namespace`、`generateName` 与白名单外字段；名称缺失或为空时 MUST 中断。

`spec` MUST 必填，缺失、为 `null`、空 map 或委托 `core.persistentVolumeClaimSpec` 后无有效输出时 MUST 中断。

#### Scenario: 嵌入形态输出结构

- **WHEN** 上下文 `_rkind` 为 `StatefulSet`，且 `metadata` 提供 `name`，`spec` 提供 `accessModes`
- **THEN** 输出只包含 `metadata` 与 `spec`，且 `metadata` 只包含 `annotations`、`labels`、`name`

#### Scenario: 嵌入形态名称来源

- **WHEN** 嵌入形态的 `metadata` 只提供 `fullname` 而未提供 `name`
- **THEN** 渲染中断

#### Scenario: 嵌入形态 spec 缺失

- **WHEN** 嵌入形态的 `spec` 缺失、为 `null` 或空 map
- **THEN** 渲染中断

## MODIFIED Requirements

### Requirement: objectMeta 的 PersistentVolumeClaim 模式

`definitions.objectMeta` MUST 为 `PersistentVolumeClaim` 身份保留受限模式与非受限模式，并 MUST 保持其他资源身份的输出行为不变。

- 受限模式（`_kind=PersistentVolumeClaim` 且 `_pkind=StatefulSetSpec` 或 `_rkind=StatefulSet`）：只输出 `annotations`、`labels`、`name`。`annotations` 唯一来源为 `pvcAnnotations`；`labels` 唯一来源为 `pvcLabels`；`name` 必填且只读取 `name`；`namespace`、`generateName` 与其他字段 MUST 忽略。
- 非受限模式（`_kind=PersistentVolumeClaim` 且无有效 `_pkind`）：按顶层资源白名单输出 `annotations`、`generateName`、`labels`、`name`、`namespace`。`annotations` 唯一来源为 `annotations`，`pvcAnnotations` 与 `pvcLabels` MUST NOT 参与且 MUST NOT 导致中断；名称按 `fullname` 优先于 `name` 解析；`namespace` MUST 经既定 namespace 能力渲染并在缺失时取 `default`。

#### Scenario: 受限模式

- **WHEN** `definitions.objectMeta` 以 `_kind=PersistentVolumeClaim` 与 `_rkind=StatefulSet` 调用，且提供 `pvcAnnotations`、`pvcLabels`、`name`
- **THEN** 只输出 `annotations`、`labels`、`name`

#### Scenario: 非受限模式使用 annotations

- **WHEN** `definitions.objectMeta` 以 `_kind=PersistentVolumeClaim` 调用且未提供 `_pkind`、`_rkind`，上下文同时提供 `annotations` 与 `pvcAnnotations`
- **THEN** 输出 `metadata.annotations` 只来自 `annotations`

#### Scenario: 非受限模式输出 namespace

- **WHEN** `definitions.objectMeta` 以 `_kind=PersistentVolumeClaim` 调用且未提供 `_pkind`、`_rkind`
- **THEN** 输出包含 `namespace`，缺失时取 `default`

#### Scenario: 其他资源身份

- **WHEN** `definitions.objectMeta` 收到非 `PersistentVolumeClaim` 的既有资源身份
- **THEN** 输出行为与本 change 前一致

## REMOVED Requirements

### Requirement: objectMeta PVC 全字段模式

- Reason: 全字段模式会把上下文中除控制键以外的全部键转为 `metadata` 字段；顶层改为扁平输入后，`accessModes`、`resources`、`storageClassName` 等 spec 字段会被写入 `metadata`，且该形态与其它顶层资源经 `definitions.objectMeta` 的白名单行为不一致。
- Migration: 顶层调用方改用扁平输入并只提供白名单 `ObjectMeta` 字段；注解改用 `annotations`（`pvcAnnotations` 在顶层不再生效）；`finalizers`、`ownerReferences` 等白名单外字段不再输出。受限模式（`apps.statefulSetSpec.volumeClaimTemplates`）不受影响，继续使用 `pvcAnnotations` 与 `pvcLabels`。

## 非目标

- 不输出 `status`，不处理 `PersistentVolumeClaimStatus` 或 `PersistentVolumeClaimList`。
- 不修改 `core.persistentVolumeClaimSpec` 的字段行为。
- 不修改 `apps.statefulSetSpec` 的调用方式与 `volumeClaimTemplates` 的输入形态。
- 不改变 `definitions.objectMeta` 对非 `PersistentVolumeClaim` 资源身份的输出行为。
- 不在本 change 修改 values、Schema、README、`docs/` 或稳定样例。
