---
updated_at: "2026-12-08T15:31:00Z"
---

# 核心命名模板 core.persistentVolumeSpec 规格

## Purpose

为父 Chart 提供渲染 Kubernetes `core/v1 PersistentVolumeSpec` 字段片段的命名模板能力，并补齐 CSI、ISCSI、SecretReference 与 VolumeNodeAffinity 共享结构渲染能力。

## ADDED Requirements

### Requirement: 命名模板标识与调用上下文

系统 MUST 提供命名模板 `core.persistentVolumeSpec`，以 `core.persistentVolume` 传入的同一原生 map 作为唯一上下文，在该 map 的顶层读取字段，并返回可嵌入 `spec` 下的 `PersistentVolumeSpec` YAML 字段片段；MUST NOT 输出 `apiVersion`、`kind`、`metadata`、`spec` 父键或 `status`。

#### Scenario: 标准调用方式

- **WHEN** 父模板以 `{{ include "core.persistentVolumeSpec" . }}` 调用
- **THEN** 返回值只包含本规格列出的 `PersistentVolumeSpec` 字段，不包含资源标识、`metadata`、`spec` 父键或 `status`

#### Scenario: 未声明字段

- **WHEN** 上下文包含本规格未列出的字段，包括已标记 Deprecated 的字段
- **THEN** 这些字段静默忽略，不进入输出

### Requirement: 字段顺序与渲染范围

系统 MUST 按 `accessModes`、`capacity`、`claimRef`、`csi`、`fc`、`hostPath`、`iscsi`、`local`、`mountOptions`、`nfs`、`nodeAffinity`、`persistentVolumeReclaimPolicy`、`storageClassName`、`volumeAttributesClassName`、`volumeMode` 的顺序输出已支持字段，且 MUST NOT 渲染该列表以外的字段。

#### Scenario: 完整输入

- **WHEN** 输入提供全部已支持字段
- **THEN** 输出按上述顺序排列，且不含列表以外的字段

#### Scenario: 仅提供必填字段

- **WHEN** 输入只提供 `capacity` 与 `accessModes`
- **THEN** 输出只包含 `accessModes` 与 `capacity`

### Requirement: capacity 渲染

系统 MUST 将 `capacity` 视为必填的原生 map，并 MUST 只输出 `storage` 键；`storage` MUST 按存储类 Quantity 的 `<integer><单位>` 规则校验并归一化，单位集合为 `Ki`、`Mi`、`Gi`、`Ti`、`Pi`、`Ei`、`k`、`M`、`G`、`T`、`P`、`E`，`0` 归一化为 `0`。`capacity` 缺失、为空、缺少 `storage` 或出现 `storage` 以外的键时 MUST 中断渲染；出现非 `storage` 键时错误信息 MUST 包含对应字段路径。

#### Scenario: 合法 capacity

- **WHEN** `capacity` 为 `{storage: 10Gi}`
- **THEN** 输出 `capacity.storage: 10Gi`

#### Scenario: 非 storage 资源键

- **WHEN** `capacity` 包含 `storage` 以外的键，例如 `{storage: 10Gi, cpu: 1}`
- **THEN** 渲染中断，错误信息包含 `capacity.cpu`

#### Scenario: capacity 缺失或为空

- **WHEN** `capacity` 缺失、为 null、为空 map 或缺少 `storage` 键
- **THEN** 渲染中断

#### Scenario: 非法 storage Quantity

- **WHEN** `capacity.storage` 不是合法的存储类 Quantity
- **THEN** 渲染中断并报告允许的单位集合

### Requirement: accessModes 渲染

系统 MUST 将 `accessModes` 视为必填且非空的 string array；每个元素 MUST 为 string，去除首尾空白后按大小写不敏感方式归一化为 `ReadWriteOnce`、`ReadOnlyMany`、`ReadWriteMany`、`ReadWriteOncePod` 之一，并按输入顺序输出。`accessModes` 缺失、为空、元素不是 string 或枚举值非法时 MUST 中断渲染；元素类型非法时错误信息 MUST 包含元素索引。

#### Scenario: 大小写归一化并保持顺序

- **WHEN** `accessModes` 为 `["readwriteonce", "ReadOnlyMany"]`
- **THEN** 输出 `accessModes` 为 `["ReadWriteOnce", "ReadOnlyMany"]`

#### Scenario: accessModes 缺失或为空

- **WHEN** `accessModes` 缺失、为 null 或为空数组
- **THEN** 渲染中断

#### Scenario: 元素类型非法

- **WHEN** `accessModes` 的元素不是 string
- **THEN** 渲染中断，错误信息包含对应元素索引

#### Scenario: 枚举值非法

- **WHEN** `accessModes` 的元素归一化后不是官方枚举值
- **THEN** 渲染中断并报告允许的官方值

### Requirement: csi 卷源渲染

系统 MUST 仅将 `csi` 接受为原生 map，并渲染为 `CSIPersistentVolumeSource`。`driver` 与 `volumeHandle` MUST 为必填 string；`controllerExpandSecretRef`、`controllerPublishSecretRef`、`nodeExpandSecretRef`、`nodePublishSecretRef`、`nodeStageSecretRef` MUST 为可选 map，每个引用 MUST 包含必填 `name` 与可选 `namespace`；`fsType` MUST 为可选且归一化为 `ext4`、`xfs`、`ntfs`；`readOnly` MUST 为可选 boolean；`volumeAttributes` MUST 为可选 map 且值必须为 string。`csi` 为 string 时 MUST 中断渲染，并提示只支持原生 map；未列出的字段 MUST 静默忽略。

#### Scenario: 最小 csi map

- **WHEN** `csi` 为 `{driver: csi.example.com, volumeHandle: vol-1}`
- **THEN** 输出只包含 `csi.driver` 与 `csi.volumeHandle`

#### Scenario: 完整 csi map

- **WHEN** `csi` 提供全部支持字段，`readOnly: false`，`volumeAttributes` 值为 string
- **THEN** 输出按 API 字段顺序包含各字段，secret 引用包含 `name` 与 `namespace`

#### Scenario: csi string

- **WHEN** `csi` 为 string
- **THEN** 渲染中断，错误信息提示只支持原生 map

#### Scenario: csi 必填缺失

- **WHEN** `driver` 或 `volumeHandle` 缺失、为空或不是 string
- **THEN** 渲染中断，错误信息包含对应字段

#### Scenario: csi 引用或属性非法

- **WHEN** 任一 `*SecretRef` 缺少 `name`，或 `volumeAttributes` 的值不是 string
- **THEN** 渲染中断，错误信息包含对应字段

### Requirement: fc / hostPath / iscsi / nfs / local 卷源渲染与字符串简写

系统 MUST 将 `fc`、`hostPath`、`iscsi`、`nfs`、`local` 接受为原生 map 或 string；string 简写 MUST 由 `core.persistentVolumeSpec` 解析为字段 map 后渲染，Definitions 子模板 MUST 只渲染 map。`fc` string MUST 接受 `[lun] <fsType> [readOnly] [targetWWNs (<value>, ...)] [wwids (<value>, ...)]`；`hostPath` string MUST 接受 `<path> [type]`；`iscsi` string MUST 接受 `<iqn> <lun> <targetPortal> [fsType] [readOnly] [iscsiInterface] [initiatorName] [chap (<discovery>, <session>)] [portals (<ip>, ...)] [<secretRef.name>]`；`nfs` string MUST 接受 `<server> <path> [readOnly]`；`local` string MUST 接受 `<path> [fsType]`，`path` MUST 为绝对路径，`fsType` 可选且 MUST 为 `ext4`、`xfs`、`ntfs` 之一。`iscsi` map MUST 以 `iqn`、`lun`、`targetPortal` 为必填，`secretRef` MUST 为 `name` 必填、`namespace` 可选的 map，其余字段按 `ISCSIPersistentVolumeSource` 可选。多个卷源同时出现时 MUST 全部渲染，MUST NOT 因互斥而中断。

#### Scenario: map 形式卷源

- **WHEN** `hostPath` 为 `{path: /data, type: DirectoryOrCreate}`，`local` 为 `{path: /mnt/disk}`
- **THEN** 输出对应的 `hostPath` 与 `local` 字段片段

#### Scenario: string 形式卷源

- **WHEN** `fc`、`hostPath`、`iscsi`、`nfs`、`local` 分别提供合法简写
- **THEN** 各卷源按对应简写解析并输出

#### Scenario: local 仅提供路径

- **WHEN** `local` 为 `/mnt/disk`
- **THEN** 输出 `local.path: /mnt/disk`，不输出 `local.fsType`

#### Scenario: local 路径或 fsType 非法

- **WHEN** `local` 的 `path` 不是绝对路径，或 `fsType` 不在允许集合内
- **THEN** 渲染中断

#### Scenario: iscsi 必填缺失

- **WHEN** `iscsi` map 缺少 `iqn`、`lun` 或 `targetPortal`
- **THEN** 渲染中断，错误信息包含对应字段

#### Scenario: 卷源类型非法

- **WHEN** `fc`、`hostPath`、`iscsi`、`nfs` 或 `local` 既不是 map 也不是 string
- **THEN** 渲染中断，错误信息包含该卷源名称

#### Scenario: 多个卷源同时出现

- **WHEN** 同时提供 `hostPath` 与 `nfs`
- **THEN** 两个卷源都出现在输出中，渲染不因互斥中断

### Requirement: mountOptions 渲染与生效条件

系统 MUST 只将 `mountOptions` 接受为 string array，逐项去除首尾空白后仅输出非空项，并 MUST NOT 提供 string 简写。仅当 `csi`、`iscsi` 或 `nfs` 至少一项被设置时才渲染 `mountOptions`；未设置这三项时即使提供 `mountOptions` 也不输出。元素不是 string 时 MUST 中断渲染。

#### Scenario: 具备生效卷源

- **WHEN** 提供 `nfs` 与 `mountOptions: [" ro ", "", "soft"]`
- **THEN** 输出 `mountOptions` 为 `["ro", "soft"]`

#### Scenario: 缺少生效卷源

- **WHEN** 未提供 `csi`、`iscsi` 或 `nfs`，但提供 `mountOptions`
- **THEN** `mountOptions` 不出现在输出中

#### Scenario: 元素类型非法

- **WHEN** `mountOptions` 的元素不是 string
- **THEN** 渲染中断，错误信息包含元素索引

### Requirement: local 与 volumeMode 的关联

系统 MUST 仅在归一化后的 `volumeMode` 为 `Filesystem` 时渲染 `local`；`volumeMode` 缺失时 MUST 按 Kubernetes 默认值 `Filesystem` 处理；`volumeMode` 为 `Block` 时 MUST NOT 输出 `local`。

#### Scenario: volumeMode 为 Block

- **WHEN** 提供 `local` 且 `volumeMode: Block`
- **THEN** 输出不包含 `local`

#### Scenario: volumeMode 为 Filesystem

- **WHEN** 提供 `local` 且 `volumeMode: Filesystem`
- **THEN** 输出包含 `local`

#### Scenario: volumeMode 缺省

- **WHEN** 提供 `local` 且未提供 `volumeMode`
- **THEN** 输出包含 `local`，且不输出 `volumeMode`

### Requirement: claimRef 与 nodeAffinity 渲染

系统 MUST 将 `claimRef` 接受为原生 map 或 string，并委托既有 `ObjectReference` 渲染能力输出；string MUST 按 `ENDPOINT_ADDRESS` 的 `target (...)` 括号内容解析，按 `name`、`namespace`、`kind`、`apiVersion`、`uid`、`resourceVersion`、`fieldPath` 顺序取值，逗号或空白分隔。系统 MUST 将 `nodeAffinity` 接受为原生 map，并只处理 `required`；`required` MUST 为以下任一形态并渲染为 `nodeAffinity.required`：包含必填 `nodeSelectorTerms` 的 NodeSelector map；非空 NodeSelectorTerm array，渲染为 `nodeSelectorTerms`；string，渲染为单个 NodeSelectorTerm 的 `matchExpressions` 条目。`claimRef` 不是 map 或 string、`nodeAffinity` 不是 map、`required` 既不是 map 也不是非空 NodeSelectorTerm array 或 string 时 MUST 中断渲染；`nodeAffinity` 的 `preferred`、`podAffinity` 与 `podAntiAffinity` MUST 静默忽略。`claimRef` 与 `nodeAffinity` 缺失、为 null、为空 map 或为空字符串时 MUST 省略对应字段。

#### Scenario: claimRef map 渲染

- **WHEN** `claimRef` 为 `{name: pvc-a, namespace: default}`
- **THEN** 输出的 `claimRef` 包含 `name` 与 `namespace`

#### Scenario: claimRef string 渲染

- **WHEN** `claimRef` 为 `pvc-a,default,PersistentVolumeClaim`
- **THEN** 输出的 `claimRef` 包含 `name: pvc-a`、`namespace: default` 与 `kind: PersistentVolumeClaim`

#### Scenario: claimRef 类型非法

- **WHEN** `claimRef` 既不是 map 也不是 string
- **THEN** 渲染中断，错误信息包含 `claimRef`

#### Scenario: nodeAffinity required 渲染

- **WHEN** `nodeAffinity` 为 `{required: {nodeSelectorTerms: [{matchExpressions: [{key: kubernetes.io/os, operator: In, values: [linux]}]}]}}`
- **THEN** 输出的 `nodeAffinity.required` 包含对应的 `nodeSelectorTerms`

#### Scenario: nodeAffinity required 为 NodeSelectorTerm array 或 string

- **WHEN** `nodeAffinity.required` 为 `[{matchExpressions: [{key: a, operator: In, values: [b]}]}]` 或 `a in (b)`
- **THEN** 输出的 `nodeAffinity.required.nodeSelectorTerms` 包含对应的 `matchExpressions`

#### Scenario: nodeAffinity 非 map

- **WHEN** `nodeAffinity` 不是 map
- **THEN** 渲染中断，错误信息包含 `nodeAffinity`

#### Scenario: required 类型非法或为空 array

- **WHEN** `nodeAffinity.required` 既不是 map、NodeSelectorTerm array 也不是 string，或为空 array
- **THEN** 渲染中断，错误信息包含 `required`

#### Scenario: nodeAffinity 其他字段

- **WHEN** `nodeAffinity` 提供 `preferred`、`podAffinity` 或 `podAntiAffinity`
- **THEN** 这些字段静默忽略，不进入输出

#### Scenario: 可选结构为空

- **WHEN** `claimRef` 或 `nodeAffinity` 缺失、为 null、为空 map 或为空字符串
- **THEN** 对应字段省略

### Requirement: 字符串字段与枚举字段

系统 MUST 将 `storageClassName` 与 `volumeAttributesClassName` 按 string 处理，去除首尾空白后非空时以带引号标量输出，为空时省略。`persistentVolumeReclaimPolicy` MUST 大小写不敏感归一化为 `Delete`、`Recycle`、`Retain` 之一；`volumeMode` MUST 大小写不敏感归一化为 `Block`、`Filesystem` 之一；非法值 MUST 中断渲染并报告允许的官方值。

#### Scenario: 字符串字段

- **WHEN** `storageClassName` 为 `"  fast  "`
- **THEN** 输出 `storageClassName: "fast"`

#### Scenario: 回收策略归一化

- **WHEN** `persistentVolumeReclaimPolicy` 为 `retain`
- **THEN** 输出 `persistentVolumeReclaimPolicy: Retain`

#### Scenario: 非法枚举

- **WHEN** `persistentVolumeReclaimPolicy` 或 `volumeMode` 不是允许值
- **THEN** 渲染中断并报告允许的官方值

### Requirement: 失败边界与错误前缀

系统自身校验的失败 MUST 使用 `[core.persistentVolumeSpec]` 前缀并包含对应字段路径；委托 `base.get` 必填检查、`base.string.enum` 枚举归一化或其他共享结构时，MUST 保留其自身失败前缀，并包含字段名或允许值。必填缺失、类型非法、`capacity` 资源键非法、`csi` string、卷源简写非法与枚举越界 MUST 中断渲染，MUST NOT 使用默认值或空输出掩盖失败。

#### Scenario: 必填字段缺失

- **WHEN** `capacity` 或 `accessModes` 缺失
- **THEN** 渲染中断，错误信息包含缺失字段名

#### Scenario: 委托失败

- **WHEN** 某个卷源、`claimRef` 或 `nodeAffinity` 的结构校验失败
- **THEN** 渲染中断并保留被委托能力自身的错误前缀

## 非目标

- 不渲染未列出的字段（含 Deprecated 字段）及未列出的卷源子字段。
- 不支持 `csi` string 简写。
- 不处理 `nodeAffinity` 的 `preferred`，也不处理 `podAffinity`、`podAntiAffinity`。
- 不处理 values schema，不在模板中实现卷源互斥校验；互斥由后续 schema `oneOf` 承担。
