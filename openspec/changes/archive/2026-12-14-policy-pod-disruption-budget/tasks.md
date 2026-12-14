# policy.podDisruptionBudget 任务

## 实施

- [x] T1 `templates/api-resources/Policy/_PodDisruptionBudgetSpec.tpl`：新增 `policy.podDisruptionBudgetSpec`，按官方顺序渲染 `maxUnavailable`、`minAvailable`、`selector`、`unhealthyPodEvictionPolicy`，含互斥、IntOrString 范围、空选择器与枚举归一化分支；对应 `预算字段互斥与 IntOrString 归一化`、`selector 的缺失与空选择器语义`、`unhealthyPodEvictionPolicy 枚举归一化`。
- [x] T2 `templates/api-resources/Policy/_PodDisruptionBudget.tpl`：新增 `policy.podDisruptionBudget`，固定 `apiVersion` 与 `kind`，设置资源身份后委托 `definitions.objectMeta` 与 `policy.podDisruptionBudgetSpec`；对应 `PodDisruptionBudget 资源身份与 metadata`。

## 验证

- [x] V1 `/tmp/sd-kube-chart/` 最小 Chart：渲染 `name` 与 `maxUnavailable: 1` 的最小输入及 `metadata` 全字段、`minAvailable: "50%"`、`selector.matchLabels`、`unhealthyPodEvictionPolicy: alwaysallow` 的完整输入，断言字段顺序、枚举归一化与无 `status`。
- [x] V2 `/tmp/sd-kube-chart/` 最小 Chart：分别渲染上下文直接提供的 `selector: {}`、缺失 `selector` 与仅在 `.Values` 提供的 `{}`，断言第一种输出空 map、后两种省略字段。
- [x] V3 `/tmp/sd-kube-chart/` 最小 Chart：逐项渲染失败输入（两者皆缺失、同时设置、`-1`、`150%`、`1.5`、`abc`、`selector: "x"`、`unhealthyPodEvictionPolicy: Never`、缺少 `name`），断言 `helm template` 失败且错误信息匹配预期字段。
