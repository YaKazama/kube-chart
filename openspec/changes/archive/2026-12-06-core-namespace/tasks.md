# core.namespace 任务

## 实施

- [x] T1 `templates/api-resources/Definitions/_ObjectMeta.tpl`：为 Namespace 增加基于 `base.rfc` 的名称渲染分支，并将 `Namespace` 加入 namespace 排除列表，同步模板说明；对应 `ObjectMeta Namespace 名称渲染`、`ObjectMeta namespace 排除`。
- [x] T2 `templates/api-resources/Core/_Namespace.tpl`：新增 `core.namespace`，完成名称解析、保留名称校验、控制键与 objectMeta 上下文隔离、apiVersion/kind/metadata 输出；对应 `名称解析与上下文隔离`、`名称校验与保留名称`、`输出结构`、`控制键`。

## 验证

- [x] V1 `/tmp/sd-kube-chart/` fixture：分别以 `name`、`fullname`、`namespace` 调用 `core.namespace`，验证优先级、`apiVersion: v1`、`kind: Namespace`、metadata 输出，以及无 `spec`、`status`、`metadata.namespace`。
- [x] V2 `/tmp/sd-kube-chart/` fixture：验证 `123-demo` 成功，`default`、`kube-system`、`My-NS`、`bad_name` 和三个名称字段全空均渲染失败。
- [x] V3 `/tmp/sd-kube-chart/` fixture：验证 `labels`、`annotations` 透传，且 `core.configMap` 等非 Namespace 资源仍输出 `metadata.namespace`。
