# fix-min-ready-seconds任务

## 实施

- [x] T1 `templates/api-resources/Apps/_DeploymentSpec.tpl`：更新 `minReadySeconds` 契约行为行与字段注释，移除 0 值门禁并直接渲染显式 0；对应 `Decision: 移除 0 值门禁`、`Decision: 契约注释同步` 与 `Requirement: minReadySeconds 显式 0 渲染`。
- [x] T2 `templates/api-resources/Apps/_DaemonSetSpec.tpl`：更新 `minReadySeconds` 契约行为行与字段注释，移除 0 值门禁并直接渲染显式 0；对应 `Decision: 移除 0 值门禁`、`Decision: 契约注释同步` 与 `Requirement: minReadySeconds 显式 0 渲染`。
- [x] T3 `templates/api-resources/Apps/_StatefulSetSpec.tpl`：更新 `minReadySeconds` 契约行为行与字段注释，移除 0 值门禁并直接渲染显式 0；对应 `Decision: 移除 0 值门禁`、`Decision: 契约注释同步` 与 `Requirement: minReadySeconds 显式 0 渲染`。
- [x] T4 `templates/api-resources/Apps/_ReplicaSetSpec.tpl`：更新 `minReadySeconds` 契约行为行、字段注释与边界说明，移除 0 值门禁并直接渲染显式 0；对应 `Decision: 移除 0 值门禁`、`Decision: 契约注释同步` 与 `Requirement: minReadySeconds 显式 0 渲染`。

## 验证

- [x] V1 `/tmp/sd-kube-chart/` 四个资源的有效输入：分别以原生 0、字符串 `"0"`、缺失、空字符串与 30 渲染 Deployment、DaemonSet、StatefulSet、ReplicaSet，预期显式 0 输出 `minReadySeconds: 0`，缺失与空字符串省略，30 输出 `minReadySeconds: 30`。
- [x] V2 `/tmp/sd-kube-chart/` 四个资源的失败输入：分别以 -1、小数、大于 2147483647 与 `abc` 渲染，预期全部中断并给出整数类型或范围错误。
