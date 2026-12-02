---
change-id: core-persistent-volume-claim
updated_at: "2026-12-02T04:32:00Z"
---

# core.persistentVolumeClaim

## 目标

- 新增 `core.persistentVolumeClaim` 命名模板，按原生 `PersistentVolumeClaim` map 渲染。
- 支持由 `apps.statefulSetSpec` 的 `volumeClaimTemplates` 调用，也支持作为顶层资源独立渲染。

## 需求

- 两种调用形态的上下文均为原生 map。
- `metadata` 必须委托 `definitions.objectMeta` 渲染；`core.persistentVolumeClaim` 不在本模板内手工过滤或拼接 metadata 字段。
- PVC 相关判断必须由 `definitions.objectMeta` 处理，包括 `pvcAnnotations` 的选择、父模板形态的字段限制与顶层形态的完整透传。
- 两种形态的注解输入键统一为 `pvcAnnotations`，输出为 `annotations`；输入中的 `annotations` 不参与 PVC metadata。
- `spec` 必须委托现有 `core.persistentVolumeClaimSpec` 渲染，不在本模板内重复实现 `PersistentVolumeClaimSpec` 字段规则。
- 不新增控制键；沿用 `_kind` / `_pkind`。
- 父模板入口上下文保留 `_kind=StatefulSetSpec`；透传给 `definitions.objectMeta` 的 metadata 上下文使用 `_kind=PersistentVolumeClaim` 与 `_pkind=StatefulSetSpec`。PVC 受限模式只渲染 `labels`（来源键 `pvcLabels`）、`pvcAnnotations`（输出为 `annotations`）与 `name`，`name` 必填且只读取 `name`，不回退 `fullname`。
- 顶层形态不依赖调用方 `_kind`，且不设置 `_pkind`；内部以 `_kind=PersistentVolumeClaim` 调用 objectMeta 的 PVC 全字段模式，完整透传原生 `metadata`，`pvcAnnotations` 输出为 `annotations`，其他字段原样保留；`pvcLabels` 与其他 `definitions.objectMeta` 内部键一样不进入顶层输出。
- 入口判定使用 `_kind`：
  - `_kind=StatefulSetSpec`：父模板嵌入形态。
  - 其他值或 `_kind` 缺失：顶层资源形态，不中断。
- 顶层入口不要求调用方提供 `_kind=PersistentVolumeClaim`；模板内部以 `_kind=PersistentVolumeClaim` 作为 objectMeta 全字段模式的控制键。
- 由父模板 `apps.statefulSetSpec` 调用时：
  - 不渲染 `apiVersion` 与 `kind`；原生 map 不需要包含这两个字段，即使包含也不在本形态生效。
  - `ObjectMeta` 只渲染 `labels`、`pvcAnnotations`（输出为 `annotations`）与 `name`，`name` 必填。
  - 输出 `spec`，且 `spec` 必填。
- 作为顶层入口时：
  - `apiVersion` 固定为 `v1`，`kind` 固定为 `PersistentVolumeClaim`，并渲染。
  - 原生 map 若提供 `apiVersion` 与 `kind`，其值应为固定值。
  - `definitions.objectMeta` 的全字段模式完整透传原生 `metadata` 的所有字段；`pvcAnnotations` 是唯一注解来源并输出为 `annotations`，输入中的 `annotations` 不参与，其他字段原样保留。
  - `spec` 必填。

## 期望输入格式

- 原生 Kubernetes map。
- 父模板调用：包含 `metadata` 与 `spec`，不要求 `apiVersion`、`kind`。
- 顶层入口：可包含 `apiVersion`、`kind`、`metadata`、`spec`；`apiVersion`、`kind` 应为固定值。

## 约束

- 入口判定只使用调用方上下文的 `_kind`；除 `StatefulSetSpec` 外的值均按顶层入口处理，不因未知值中断。`_pkind` 不参与入口判定，仅作为 `definitions.objectMeta` 的资源身份控制键；注入 metadata 的控制键不影响入口。
- `apps.statefulSetSpec` 必须在 `volumeClaimTemplates` 的每个元素上设置 `_kind=StatefulSetSpec` 后调用 `core.persistentVolumeClaim`，并将其输出作为数组元素。
- 顶层入口输出完整 `PersistentVolumeClaim` 资源；父模板调用只输出 `metadata` 与 `spec`。
- 顶层入口的 `apiVersion` 与 `kind` 以固定值输出，不以输入值为准。
- 需要扩展 `definitions.objectMeta`，新增 PVC 受限模式与 PVC 全字段模式；其现有其他资源行为不得改变，PVC 分支必须按入口隔离。

## 验收

- 父模板调用：输出不包含 `apiVersion` 与 `kind`；`metadata` 仅包含 `labels`、`pvcAnnotations` 映射得到的 `annotations` 与 `name`，`labels` 来自 `pvcLabels` 且缺失或为空时回退为 `name` 标签，`name` 缺失或为空时中断；`spec` 存在，缺失或为空时中断。
- 顶层入口：输出 `apiVersion: v1` 与 `kind: PersistentVolumeClaim`；`metadata` 保留原生全部字段，`pvcAnnotations` 是唯一注解来源并输出为 `annotations`，输入中的 `annotations` 不参与；`spec` 缺失或为空时中断。
- 两种入口的输出均可被 Helm 解析为有效 YAML。
- `metadata` 输出来自 `definitions.objectMeta`，`core.persistentVolumeClaim` 不包含手工 metadata 过滤逻辑。

## 非目标

- 不输出 `status`，不处理 `PersistentVolumeClaimStatus` 或 `PersistentVolumeClaimList`。
- 不修改 `core.persistentVolumeClaimSpec` 的字段行为。
- 不改变 `definitions.objectMeta` 对其他资源身份的输出行为。
- 不改变 `apps.statefulSetSpec` 除 `volumeClaimTemplates` 调用上下文外的字段行为。
- 不在本 change 修改 values、Schema、README、`docs/` 或稳定样例。
