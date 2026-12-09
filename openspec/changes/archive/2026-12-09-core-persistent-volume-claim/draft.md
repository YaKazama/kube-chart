---
change-id: core-persistent-volume-claim
updated_at: "2026-12-09T06:06:20Z"
---

# core.persistentVolumeClaim

## 目标

- 新增 `core.persistentVolumeClaim` 顶层能力，渲染 PersistentVolumeClaim 资源。
- 顶层形态的 `metadata` 与 `spec` 子模板复用 Chart 已有实现，上下文以 `.` 原样透传。

## 需求

- 模板名称为 `core.persistentVolumeClaim`，上下文为 `.`：`{{ include "core.persistentVolumeClaim" . }}`。
- 顶层形态输入为扁平 map：`ObjectMeta` 字段与 `PersistentVolumeClaimSpec` 字段并列在 `.` 上，不嵌套 `metadata` / `spec` 子 map。
- 字段按 Kubernetes 官方文档顺序渲染：`apiVersion`、`kind`、`metadata`、`spec`。
- `apiVersion` 固定为 `v1`，`kind` 固定为 `PersistentVolumeClaim`，输入中的同名字段不影响输出。
- 不渲染 `status`。
- `metadata` 子模板固定为 `definitions.objectMeta`，以 `.` 原样透传。
- `spec` 子模板固定为 `core.persistentVolumeClaimSpec`，以 `.` 原样透传。
- `spec` 不能为空：`core.persistentVolumeClaimSpec` 返回空输出时中断渲染。
- 顶层 `metadata` 采用白名单模式，与 `core.configMap`、`core.secret`、`core.endpoints`、`core.limitRange`、`core.node`、`core.persistentVolume` 一致。
- 顶层注解唯一来源为 `annotations`；`pvcAnnotations`、`pvcLabels` 在顶层静默忽略，不报错。
- 顶层名称沿用 `base.name` 规则：`fullname` 优先于 `name`；`metadata` 渲染为空时中断。
- 顶层输出 `namespace`，经 `base.namespace` 按 RFC1123 校验，缺省为 `default`。
- 嵌入形态保持现状：`_rkind=StatefulSet` 时只输出 `metadata` 与 `spec`，不输出 `apiVersion` 与 `kind`；嵌入形态输入仍为嵌套 `metadata` / `spec`。
- 嵌入形态的受限 metadata 规则不变：注解唯一来源 `pvcAnnotations`、标签唯一来源 `pvcLabels`、名称只读 `name`、不输出 `namespace` 与其他字段。

## 期望输入格式

- 顶层形态：

  ```yaml
  name: <string>
  # namespace / labels / annotations / generateName / fullname 等 ObjectMeta 字段
  accessModes:
    - <string>
  resources:
    requests:
      storage: <string>
  # storageClassName / volumeMode / volumeName 等 PersistentVolumeClaimSpec 字段
  ```

- 嵌入形态：由 `apps.statefulSetSpec.volumeClaimTemplates` 逐项调用，元素形如：

  ```yaml
  - metadata:
      name: <string>
      pvcLabels:
        <string>: <string>
      pvcAnnotations:
        <string>: <string>
    spec:
      accessModes:
        - <string>
  ```

## 约束

- 遵循项目基线：Kubernetes API `>= v1.36.0`，Helm `>= 4.0.0`。
- 仅使用 Helm 内置函数、Go Template、Sprig 与 Helm 特有函数。
- `metadata` 与 `spec` 由子模板单一来源渲染，不在本模板内拼装字段。
- 本 change 不修改 `apps.statefulSetSpec`。
- 本 change 不修改 `core.persistentVolumeClaimSpec` 的字段行为。
- `definitions.objectMeta` 的改动在本 change 内完成：移除 PVC 全字段模式，PVC 非受限模式注解来源改为 `annotations`，`PersistentVolumeClaim` 移出 namespace 排除列表。

## 非目标

- 不渲染 `status`。
- 不引入新的 `metadata`、`spec` 渲染逻辑。
- 顶层不保留嵌套 `metadata` / `spec` 输入形态。
- 顶层不输出 `finalizers`、`ownerReferences` 等白名单外的 ObjectMeta 字段。
- 本 change 不新增 `examples/PersistentVolumeClaim.yaml`，不修改 `docs/`、README 或稳定样例。

## 验收

- 顶层渲染：输入扁平 map，输出依次包含 `apiVersion: v1`、`kind: PersistentVolumeClaim`、`metadata`、`spec`。
- 输入错误的 `apiVersion` / `kind` 时，输出仍为固定值。
- 顶层 `metadata` 只包含白名单字段；`accessModes`、`resources`、`storageClassName` 等 spec 字段不出现在 `metadata` 中。
- 顶层输出不包含 `status`。
- 顶层 `annotations` 生效；`pvcAnnotations` 与 `pvcLabels` 不出现在输出且不中断。
- 顶层 `fullname` 优先于 `name`；两者皆空时中断。
- 顶层未提供 `namespace` 时输出 `namespace: "default"`。
- `spec` 委托结果为空时中断，错误信息包含 `[core.persistentVolumeClaim]` 与 `spec`。
- 嵌入形态：`_rkind=StatefulSet` 时只输出 `metadata` 与 `spec`，`metadata` 只含 `annotations`、`labels`、`name`，`name` 缺失时中断。
- 其它顶层资源经 `definitions.objectMeta` 的输出与变更前一致。

## 开放问题

- 无阻塞性开放问题。
