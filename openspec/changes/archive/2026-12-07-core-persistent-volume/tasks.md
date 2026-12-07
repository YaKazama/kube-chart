# 核心命名模板 core.persistentVolume 任务

## 实施

- [x] T1 `templates/api-resources/Core/_PersistentVolume.tpl`：新增 `core.persistentVolume`，按 `apiVersion`、`kind`、`metadata`、`spec` 顺序渲染；`metadata` 委托 `definitions.objectMeta` 后移除 `namespace`，`spec` 以同一 `.` 委托 `core.persistentVolumeSpec`；对应 `固定顶层标识并按官方字段顺序输出`、`复用 core.node 的 metadata 委托模式并移除 namespace`、`以同一上下文占位委托 core.persistentVolumeSpec`。

## 验证

- [x] V1 `/tmp/sd-kube-chart/` 最小有效输入：新建最小 application Chart，提供同名 `core.persistentVolumeSpec` fixture 与含 `name` 的上下文，执行 `helm template`；预期输出仅含一个 `PersistentVolume`，字段依次为 `apiVersion: v1`、`kind: PersistentVolume`、`metadata`、`spec`。
- [x] V2 `/tmp/sd-kube-chart/` 较完整有效输入：输入 `annotations`、`labels`、`name`、`namespace` 与 `status`，执行 `helm template`；预期 `metadata` 含 `annotations`、`labels`、`name` 且不含 `namespace`，输出不含 `status`。
- [x] V3 `/tmp/sd-kube-chart/` 关键失败输入：fixture 返回非法 YAML，执行 `helm template`；预期渲染中断且错误信息包含 `[core.persistentVolume] spec`。
