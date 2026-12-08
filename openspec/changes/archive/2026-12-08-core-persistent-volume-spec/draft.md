---
change-id: core-persistent-volume-spec
updated_at: "2026-12-08T15:37:00Z"
---

# core.persistentVolumeSpec

## 目标

- 为 `core.persistentVolumeSpec` 定义并支持原生 map 形式的 PersistentVolume 规格输入。
- 该值渲染为 PersistentVolume `spec` 字段内容，与既有 `core.podSpec` 等核心命名的用法一致。

## 需求

- `core.persistentVolumeSpec` 的上下文为原生 map。
- 必填字段：`capacity`、`accessModes`。
- 互斥卷源：`csi`、`fc`、`hostPath`、`iscsi`、`local`、`nfs`。
- `csi` 只接受原生 map；`fc`、`hostPath`、`iscsi`、`local`、`nfs` 接受原生 map 或 string。
- 可选字段：`claimRef`、`mountOptions`、`nodeAffinity`、`storageClassName`、`volumeAttributesClassName`、`volumeMode`、`persistentVolumeReclaimPolicy`。
- `mountOptions` 与 `csi`、`iscsi`、`nfs` 的关联体现在渲染：仅当设置了 `csi`、`iscsi` 或 `nfs` 中的一项时才渲染 `mountOptions`。
- `local` 仅当 `volumeMode=Filesystem` 时渲染；`volumeMode` 缺省时按 Kubernetes 默认值 `Filesystem` 处理。
- 除上述字段外，其他字段（含已标记 Deprecated 的字段）不渲染。

## 期望输入格式

- `capacity`：object，只支持 `storage` 键；出现其他资源键时中断。
- `accessModes`：枚举值 `ReadWriteOnce`、`ReadOnlyMany`、`ReadWriteMany`、`ReadWriteOncePod`。
- `csi`：只接受原生 map；字段为 `controllerExpandSecretRef`、`controllerPublishSecretRef`、`driver`、`fsType`、`nodeExpandSecretRef`、`nodePublishSecretRef`、`nodeStageSecretRef`、`readOnly`、`volumeAttributes`、`volumeHandle`。
  - `driver`、`volumeHandle` 必填；`*SecretRef` 可选，`name` 必填、`namespace` 可选；`fsType` 枚举 `ext4`、`xfs`、`ntfs`；`volumeAttributes` 值必须为 string。
  - string 输入中断，提示只支持原生 map。
- `fc`、`hostPath`、`nfs`：原生 map 或 string；string 形式参考 `definitions.volume` 对应卷源的解析，并归一化为 map 后交给对应 Definitions 模板。
- `iscsi`：原生 map 或 string；字段按 `ISCSIPersistentVolumeSource`。
  - `iqn`、`lun`、`targetPortal` 必填；`secretRef` 为 `name`/`namespace`，`name` 必填。
  - string 形式参考 `K8S.VOLUME.ISCSI` 与 `definitions.iscsiVolumeSource`；`secretRef` 仅提供 name。
- `local`：原生 map 或 string。
  - string 形式为 `<path> [fsType]`，以空白分隔；`fsType` 可选；`path` 为绝对路径，`fsType` 枚举 `ext4`、`xfs`、`ntfs`。
- `claimRef`：原生 map 或 string。
  - string 形式参考 `ENDPOINT_ADDRESS` 的 `target (...)` 括号内容，按 `name`、`namespace`、`kind`、`apiVersion`、`uid`、`resourceVersion`、`fieldPath` 顺序解析，逗号或空白分隔。
- `nodeAffinity`：原生 map；只处理 `required`。
  - `required` 接受与 Deployment `affinity.nodeAffinity.requiredDuringSchedulingIgnoredDuringExecution` 相同的 NodeSelector map（含 `nodeSelectorTerms`）。
  - `required` 另接受非空 NodeSelectorTerm array（作为 `nodeSelectorTerms`）与 string（作为单个 `matchExpressions` 条目）。
- `persistentVolumeReclaimPolicy`：枚举值 `Delete`、`Recycle`、`Retain`。
- `volumeMode`：枚举值 `Block`、`Filesystem`。

## 约束

- 渲染范围严格限定为上文列出的字段，不做字段透传。
- 本次不处理 values schema：字段格式与互斥约束由 schema 在开发完成后统一处理。
- 互斥卷源的判定落点为 schema `oneOf`，本次 change 只记录，不在模板中实现；多个卷源同时出现时模板全部渲染，不做取舍。
- `fsType` 为正确拼写。
- `capacity.storage` 按 `base.quantity.storage` 规则校验并归一化。
- `mountOptions` 只接受 string array，逐项去除首尾空白后非空时输出，不提供 string 简写。
- `accessModes` 沿用 `core.persistentVolumeClaimSpec` 的归一化：逐项校验 string、去除首尾空白后大小写不敏感匹配枚举，保持输入顺序。
- `local` 的解析由 `core.persistentVolumeSpec` 承担，本 change 新增的 `definitions.localVolumeSource` 只负责渲染字段 map。
- 卷源 string 简写统一由 `core.persistentVolumeSpec` 解析并归一化为 map；Definitions 子模板只渲染 map。
- 新增 `definitions.secretReference`（`name` 必填、`namespace` 可选）、`definitions.csiPersistentVolumeSource`、`definitions.iscsiPersistentVolumeSource`、`definitions.volumeNodeAffinity`、`definitions.localVolumeSource`。
- `fc`、`hostPath`、`nfs` 直接复用 `definitions.fcVolumeSource`、`definitions.hostPathVolumeSource`、`definitions.nfsVolumeSource`；`local` 由新增 `definitions.localVolumeSource` 渲染；不再使用 `definitions.volume`。
- `local` string 采用派生正则 `^\s*(/\S+)(?:\s+((?i:ext4|xfs|ntfs)))?\s*$`，并在 `base.env` 新增 `K8S.VOLUME.LOCAL`；`fsType` 省略时不输出、不注入默认值。
- `definitions.volumeNodeAffinity.required` 接受 NodeSelector map、非空 NodeSelectorTerm array 或 string；array 组装为 `nodeSelectorTerms`，string 组装为单个 `matchExpressions` 条目，最终统一委托 `definitions.nodeSelector`。
- `csi` string 中断文案为 `[core.persistentVolumeSpec] csi: string input is not supported, use native map format`。

## 非目标

- 不新增未列出字段（含 Deprecated 字段）的渲染支持。
- 不支持 `csi` string 简写。
- 不处理 `nodeAffinity` 的 `preferred`，也不处理 `podAffinity`、`podAntiAffinity`。

## 验收

- 提供包含全部支持字段的输入时，渲染结果只包含列出的字段。
- `capacity` 只渲染 `storage`，`accessModes` 只渲染归一化后的枚举值。
- `local` 在 `volumeMode=Block` 时不出现在渲染结果中。
- `mountOptions` 仅在提供 `csi`、`iscsi` 或 `nfs` 时渲染。
- 多个卷源同时出现时全部渲染，不报互斥错误。
- `claimRef` 以 string 提供时渲染为对应 `ObjectReference` 字段。
- `claimRef` 与 `nodeAffinity` 缺失、为 null、为空 map 或为空字符串时，对应字段不出现在输出中。
- `csi` 以 string 提供时渲染中断并提示只支持原生 map。
- `local` 以 `<path>`（省略 fsType）提供时正常渲染且不输出 `fsType`。
- `nodeAffinity.required` 以 NodeSelector map 提供时渲染为 `nodeAffinity.required`。
- `nodeAffinity.required` 以非空 NodeSelectorTerm array 或 string 提供时同样渲染为 `nodeAffinity.required`；空 array 与既非 map、array 也非 string 的取值中断渲染。
- `csi`、`iscsi`、`local` 使用新增 Definitions 模板；`fc`、`hostPath`、`nfs` 使用现有模板；渲染不再依赖 `definitions.volume`。
- 缺少必填字段、`capacity` 出现非 `storage` 键或枚举越界时渲染失败并指出字段路径。

## 开放问题

- 无。
