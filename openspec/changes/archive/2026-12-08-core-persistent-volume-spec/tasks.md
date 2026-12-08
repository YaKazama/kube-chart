# core.persistentVolumeSpec 任务

## 实施

- [x] T1 `templates/base/_env.tpl`：在 `K8S.VOLUME` 下新增 `LOCAL: "^\\s*(/\\S+)(?:\\s+((?i:ext4|xfs|ntfs)))?\\s*$"`；对应 `fc / hostPath / iscsi / nfs / local 的 string 归一化`。
- [x] T2 `templates/api-resources/Definitions/_SecretReference.tpl`：新增 `definitions.secretReference`，`name` 必填、`namespace` 可选，按 `name`、`namespace` 输出；对应 `definitions.secretReference 渲染`。
- [x] T3 `templates/api-resources/Definitions/_CSIPersistentVolumeSource.tpl`：新增 `definitions.csiPersistentVolumeSource`，`driver`、`volumeHandle` 必填，5 个 `*SecretRef` 委托 `definitions.secretReference`，`fsType` 枚举、`readOnly` 布尔、`volumeAttributes` 值必须为 string；对应 `definitions.csiPersistentVolumeSource 渲染`。
- [x] T4 `templates/api-resources/Definitions/_ISCSIPersistentVolumeSource.tpl`：新增 `definitions.iscsiPersistentVolumeSource`，`iqn`、`lun`、`targetPortal` 必填，`secretRef` 委托 `definitions.secretReference`，门禁与归一化参考 `definitions.iscsiVolumeSource`；对应 `definitions.iscsiPersistentVolumeSource 渲染`。
- [x] T5 `templates/api-resources/Definitions/_VolumeNodeAffinity.tpl`：新增 `definitions.volumeNodeAffinity`，只读取 `required`，按 NodeSelector map、非空 NodeSelectorTerm array 或 string 归一化后委托 `definitions.nodeSelector`；对应 `definitions.volumeNodeAffinity 渲染`。
- [x] T6 `templates/api-resources/Definitions/_LocalVolumeSource.tpl`：新增 `definitions.localVolumeSource`，`path` 必填、`fsType` 可选，按 `fsType`、`path` 输出；对应 `fc / hostPath / iscsi / nfs / local 卷源渲染与字符串简写`。
- [x] T7 `templates/api-resources/Core/_PersistentVolumeSpec.tpl`：重写卷源分派与 string 归一化，接入 csi/iscsi/secretReference/volumeNodeAffinity/localVolumeSource 新模板及 fc/hostPath/nfs 现有模板，保持 claimRef、mountOptions、local/volumeMode、字符串与枚举、失败前缀行为；对应 `csi 卷源仅接受 map`、`fc / hostPath / iscsi / nfs / local 的 string 归一化`、`claimRef 渲染`、`卷源与 mountOptions 的前置取值`、`local 与 volumeMode 默认值`、`字符串与枚举字段`、`失败前缀与委托错误`。
- [x] T8 `templates/api-resources/Core/_PersistentVolume.tpl`：更新 `core.persistentVolume` 契约注释中 `core.persistentVolumeSpec` 的可用性说明；对应 `父模板可用性注释`。

## 验证

- [x] V1 `/tmp/sd-kube-chart/` 最小有效输入：加载真实 `base/`、`_PersistentVolumeSpec.tpl`、`_SecretReference.tpl`、`_CSIPersistentVolumeSource.tpl`、`_ISCSIPersistentVolumeSource.tpl`、`_VolumeNodeAffinity.tpl`、`_FCVolumeSource.tpl`、`_HostPathVolumeSource.tpl`、`_NFSVolumeSource.tpl`、`_LocalVolumeSource.tpl`、`_NodeSelector.tpl` 及其 `_NodeSelectorTerm.tpl`、`_NodeSelectorRequirement.tpl` 依赖、`_ObjectReference.tpl`；仅提供 `capacity` 与 `accessModes` 执行 `helm template`；预期输出只含 `accessModes`、`capacity`。
- [x] V2 `/tmp/sd-kube-chart/` 完整 map 输入：提供全部支持字段与 csi/iscsi/fc/hostPath/nfs/local map 形式、`claimRef` map/string、`nodeAffinity.required` 的 NodeSelector map 形态；预期输出顺序符合 API 文档，`capacity.storage` 与枚举归一化，secret 引用包含 `name`/`namespace`。
- [x] V3 `/tmp/sd-kube-chart/` 字符串简写：分别以 fc/hostPath/iscsi/nfs/local 合法简写与 `local: "/mnt/disk"` 执行 `helm template`；预期各卷源正常渲染，`local` 省略 fsType 时不输出 `fsType`。
- [x] V4 `/tmp/sd-kube-chart/` 条件行为：`volumeMode: Block` 时 `local` 缺席；`volumeMode` 缺省时 `local` 出现；仅 `hostPath` 时 `mountOptions` 不输出；`hostPath` 与 `nfs` 同时提供时两者都输出。
- [x] V5 `/tmp/sd-kube-chart/` csi/iscsi 失败输入：`csi` string、`driver`/`volumeHandle` 缺失、`*SecretRef` 缺 name、`volumeAttributes` 非 string、`iscsi` 缺 `iqn`/`lun`/`targetPortal`、`secretRef` 缺 name；预期渲染中断并保留对应错误前缀。
- [x] V6 `/tmp/sd-kube-chart/` 关键失败输入：`capacity`/`accessModes` 缺失或为空、`capacity` 含非 `storage` 键、`accessModes` 元素非 string 或枚举非法、`mountOptions` 元素非 string、卷源类型非法、`local` 路径非绝对或 `fsType` 非法、`claimRef` 非 map/string 或字段超过 7 个、`nodeAffinity` 非 map、`required` 非 map/array/string 或为空 array、`volumeMode`/`persistentVolumeReclaimPolicy` 枚举非法；预期渲染中断并保留对应错误前缀。
- [x] V7 `/tmp/sd-kube-chart/` `nodeAffinity.required` 形态：分别以 NodeSelector map、非空 NodeSelectorTerm array 与 string 提供 `required` 执行 `helm template`；预期均输出 `nodeAffinity.required.nodeSelectorTerms`；空 array、既非 map/array 也非 string 的取值与 array 元素非 map 时中断并保留对应错误前缀。
