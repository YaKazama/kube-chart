# ReplicaSet 与 DaemonSetSpec minReadySeconds 任务

## 实施

- [x] T1 `templates/api-resources/Apps/_ReplicaSetSpec.tpl`：新增 `apps.replicaSetSpec`，按 `minReadySeconds`、`replicas`、`selector`、`template` 顺序渲染并实现字段校验；写入范围仅限 `apps.replicaSetSpec` 定义块；对应 `ReplicaSetSpec 字段范围与顺序`、`ReplicaSetSpec minReadySeconds 取值`、`ReplicaSetSpec replicas 取值`、`ReplicaSetSpec selector 渲染`、`ReplicaSetSpec template 渲染`。
- [x] T2 `templates/api-resources/Apps/_ReplicaSet.tpl`：新增 `apps.replicaSet`，固定 `apiVersion` 与 `kind`，将同一 `.` 透传给 metadata 与 `apps.replicaSetSpec`；写入范围仅限 `apps.replicaSet` 定义块；对应 `ReplicaSet 资源渲染`。
- [x] T3 `templates/api-resources/Apps/_DaemonSetSpec.tpl`：将 `minReadySeconds` 的显式 `0` 改为省略并同步契约注释；写入范围仅限 `minReadySeconds` 注释与渲染段；对应 `DaemonSetSpec minReadySeconds 取值`。

## 验证

- [x] V1 最小 ReplicaSet：在 `/tmp/sd-kube-chart/`（沙箱环境为 `$TMPDIR/sd-kube-chart/`）新建最小 application Chart，加载仓库真实模板并执行 `helm template`，确认 `apiVersion`、`kind`、`metadata`、`spec` 顺序及最小合法输出；真实依赖，不使用 fixture。
- [x] V2 完整 ReplicaSet：使用 `minReadySeconds: 30`、`replicas: 0`、`matchExpressions` 与完整容器字段执行 `helm template`，确认 `minReadySeconds` 输出、`replicas: 0` 保留及 selector/template 内容；真实依赖，不使用 fixture。
- [x] V3 关键失败：覆盖缺少 `selector`、缺少容器、`selector` 非 map、`minReadySeconds`/`replicas` 负数或越界、非整数输入，确认 `helm template` 失败并中断；真实依赖，不使用 fixture。
- [x] V4 DaemonSet 回归：确认 `minReadySeconds: 0` 不输出、`30` 输出、缺失不输出，且其他字段保持现有行为；真实依赖，不使用 fixture。
- [x] V5 上下文透传：仅以 `.` 调用 `apps.replicaSet` 与 `apps.replicaSetSpec`，确认无需构造 `Context` 即可渲染；真实依赖，不使用 fixture。
