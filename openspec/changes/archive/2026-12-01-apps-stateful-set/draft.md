---
change-id: apps-stateful-set
updated_at: "2026-12-01T14:53:06Z"
---

# apps.statefulSet

## 目标

- 新增 `apps.statefulSet` 模板，渲染 Kubernetes `apps/v1` StatefulSet 资源。
- 同批创建并处理其 spec 与子模板：`apps.statefulSetSpec`、`definitions.statefulSetOrdinals`、`definitions.statefulSetPersistentVolumeClaimRetentionPolicy`、`definitions.statefulSetUpdateStrategy`、`definitions.rollingUpdateStatefulSetStrategy`。

## 需求

- `apps.statefulSet` 以根上下文 `.` 透传方式接收输入，输出 `apiVersion`、`kind`、`metadata`、`spec`；资源结构与校验方式与 Deployment / DaemonSet 保持一致。
- 字段按 Kubernetes 官方定义及顺序处理；`spec` 必填。
- `apps.statefulSetSpec` 中 `selector`、`template`、`serviceName` 必填，其余字段可选。
- `selector` 复用 `definitions.labelSelector`，`template` 复用 `core.podTemplateSpec`，不重复实现。
- `replicas` 接受大于等于 0 的整数；缺失时不渲染，显式 0 必须渲染；负值或非法值中断报错。
- `podManagementPolicy` 只接受 `OrderedReady`、`Parallel`。
- `ordinals` 委托 `definitions.statefulSetOrdinals`：仅支持 `start` 键；原生 map 只保留 `start`，integer 清洗为 `start` 后向下传递。
- `ordinals` 为 integer 且值为 0 时不渲染；map 形态 `start: 0` 渲染为 0。
- `ordinals` 有值时校验 `start <= replicas`，大于 `replicas` 中断报错；`replicas` 缺失时按官方默认值 1 比较。
- `persistentVolumeClaimRetentionPolicy` 委托 `definitions.statefulSetPersistentVolumeClaimRetentionPolicy`：原生 map 原样向下传递，string 按“期望输入格式”解析；`whenDeleted`、`whenScaled` 均为可选。
- `updateStrategy` 委托 `definitions.statefulSetUpdateStrategy`：原生 map 原样向下传递，string 按“期望输入格式”解析；`type` 枚举以官方文档为准。
- `definitions.statefulSetUpdateStrategy` 参考 Deployment / DaemonSet 实现：`type` 缺失或为空时不输出并使用 API 默认值，非空时归一化并校验枚举；`rollingUpdate` 委托 `definitions.rollingUpdateStatefulSetStrategy`，`type` 为 `OnDelete` 时不渲染滚动参数。
- `definitions.rollingUpdateStatefulSetStrategy` 处理 `maxUnavailable` 与 `partition`：`maxUnavailable` 为数字或百分比且不能为 0，`partition` 仅为数字且大于等于 0；非法值中断报错。
- `volumeClaimTemplates` 按 array 类型处理，逐项委托 `include "core.persistentVolumeClaim"` 占位；该子模板本次不创建，非空数组会因模板未定义而渲染失败，实际渲染由后续 change 处理。
- `minReadySeconds`、`revisionHistoryLimit` 按 Deployment / DaemonSet 既有整数语义处理（0 值抑制、int32 上限）。
- 枚举校验大小写不敏感并归一化为官方值，沿用现有 Apps 模板语义。

## 期望输入格式

<!-- 只填写用户明确指定的本次特殊限制。 -->

- `ordinals`：原生 map（仅 `start` 键），或 integer（等价于 `start`）。
- `persistentVolumeClaimRetentionPolicy`：原生 map，或 string；string 抽象格式 `[whenDeleted][ whenScaled]`，按位置捕获，`whenDeleted`、`whenScaled` 均可省略，枚举值均为 `Retain`、`Delete`。
- `updateStrategy`：原生 map，或 string；string 抽象格式 `<type>[ maxUnavailable][partition]`，按位置捕获，`maxUnavailable` 为数字或百分比值，`partition` 仅为数字且必须大于等于 0。
- `replicas`：整数，大于等于 0。

## 约束

- 字段枚举值以官方文档为准。
- 上下文 `.` 透传，不重构入参层次。
- 仅使用 Helm 内置函数、Go Template、Sprig 与 Helm 特有函数。
- 归一化、空值省略与失败语义保持与 Deployment / DaemonSet 一致；代码精练简洁。
- 非 map 必填值的失败边界与既有 Apps 模板一致。

## 非目标

- 不创建 `core.persistentVolumeClaim`，`volumeClaimTemplates` 的子模板实现与可用渲染由后续 change 处理。
- 不改动 Deployment / DaemonSet 既有行为。
- 不更新 values、Schema、README、`docs/` 与样例。

## 验收

- 合法输入渲染出字段顺序符合官方定义的 `apps/v1` StatefulSet。
- `ordinals` 的 integer 形态与含相同 `start` 的 map 形态渲染为等价结果。
- `ordinals` 为 integer 0 时不渲染该字段；map 形态 `start: 0` 渲染为 `start: 0`。
- `ordinals.start` 大于 `replicas` 时中断并给出含模板名的错误；`replicas` 缺失时按 1 判定。
- `replicas: 0` 渲染为 0；负值或非法值中断并给出含模板名的错误。
- `updateStrategy` 为 `OnDelete` 时不渲染 `rollingUpdate`。
- `updateStrategy.rollingUpdate.maxUnavailable` 为 0 时中断。
- 枚举越界、string 简写不匹配格式时中断并给出含模板名的错误。
- 非空 `volumeClaimTemplates` 因 `core.persistentVolumeClaim` 未定义而渲染失败；空数组省略该字段。
- `selector`、`template` 或 `serviceName` 缺失时中断；合法输入恒输出非空 `spec`。

## 开放问题

- 无。
