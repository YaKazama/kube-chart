# apps.DaemonSet 任务

## 实施

- [x] T1 `templates/api-resources/Apps/_DaemonSetSpec.tpl`：新增 `apps.daemonSetSpec`，只按顺序渲染必填 `selector` 与 `template`，实现 selector 清洗、基础标签左优合并与 `definitions.labelSelector` 委托，以及 `core.podTemplateSpec` 透传和解析错误、非空检查；对应 `spec 最小字段闭环`、`selector 清洗与标签合并`、`template 只读透传`。
- [x] T2 `templates/api-resources/Apps/_DaemonSet.tpl`：新增 `apps.daemonSet`，原地设置 `_kind` 为 `DaemonSet`，按顺序输出 `apiVersion`、`kind`、`metadata` 与 `spec`，并为两个字段实现解析错误与必填非空保护；对应 `资源身份与字段委托`。

## 验证

- [x] V1 `/tmp/sd-kube-chart/` 最小 application Chart：加载两个 write boundary 与真实依赖，使用最小有效输入执行 `helm template`，验证输出单个 `apps/v1` DaemonSet，字段顺序为 `apiVersion`、`kind`、`metadata`、`spec`，`spec` 含 `selector.matchLabels` 补齐结果与 `template`，且不含 `status` 与 `---`。
- [x] V2 `/tmp/sd-kube-chart/` 最小 application Chart：使用较完整输入执行 `helm template`，覆盖 `labels`、`annotations`、`namespace`、`selector.matchLabels` 覆盖基础标签、`selector.matchExpressions` 字符串与对象写法，并验证 `minReadySeconds`、`revisionHistoryLimit`、`updateStrategy` 不输出且不失败。
- [x] V3 `/tmp/sd-kube-chart/` 最小 application Chart：分别使用缺失 `selector`、标量 `selector`、缺失 `containers` 与缺失 `name` 的输入执行 `helm template`，验证缺失 `selector` 以 `[apps.daemonSetSpec] selector:` 中断、标量 `selector` 中断渲染、缺失 `containers` 以 `[core.podSpec] containers:` 传播、缺失 `name` 以 `[base.name] name/fullname:` 中断。
- [x] V4 静态检查两个 write boundary 的模板注释位置、空白、冲突标记与文件末尾换行；不声明完整 Chart 发布检查。
