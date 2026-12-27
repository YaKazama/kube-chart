# 统一 Quantity 与 Time/Duration 校验任务

## 实施

- [x] T1 `templates/base/_env.tpl`：将 `K8S.QUANTITY_GENERIC` 更新为官方 Quantity 语法，将 `K8S.TIME` 收窄为 RFC3339，新增 `K8S.DURATION` 覆盖 Go duration（含 `.5s`、`1.s`），并同步紧邻注释；对应 `通用 Quantity 语法`、`base.time 的整数秒、Duration 与 Time 校验` 与 Decision `通用 Quantity 正则按官方语法校正`、`Time 与 Duration 正则拆分`。
- [x] T2 `templates/base/_k8s.tpl`：`base.quantity` 分派新增 `generic` 类别，新增 `base.quantity.generic`（经 `base.scalar` 分类并用 `K8S.QUANTITY_GENERIC` 校验后返回 trim 原文本），更新契约注释；`base.time` 调整为整数秒转换后依次匹配 `K8S.DURATION` 与 `K8S.TIME`；对应 `base.quantity 通用 Quantity 分派`、`base.time 的整数秒、Duration 与 Time 校验` 与 Decision `通用 Quantity 并入 base.quantity 分派`、`Time 与 Duration 正则拆分`、`保持既有类别与整数秒入口`。
- [x] T3 `templates/api-resources/Definitions/_Quantity.tpl`：删除该文件以移除 `definitions.quantity`；对应 `base.quantity 通用 Quantity 分派` 与 Decision `通用 Quantity 并入 base.quantity 分派`。
- [x] T4 `templates/api-resources/Definitions/_MetricTarget.tpl`：将 `averageValue` 与 `value` 从 `definitions.quantity` 切换为 `base.quantity` 的 `generic` 类别；对应 `base.quantity 通用 Quantity 分派` 与 Decision `通用 Quantity 并入 base.quantity 分派`。
- [x] T5 `templates/api-resources/Definitions/_HPAScalingRules.tpl`：更新 `tolerance` 的契约注释，并将 `tolerance` 从 `definitions.quantity` 切换为 `base.quantity` 的 `generic` 类别；对应 `base.quantity 通用 Quantity 分派` 与 Decision `通用 Quantity 并入 base.quantity 分派`。
- [x] T6 `openspec/references/core-capabilities.md`：更新 Quantity 条目补充 `generic` 类别并移除 `definitions.quantity` 描述，新增 `base.time` 条目描述整数秒转换、Go duration 与 RFC3339 边界。

## 验证

- [x] V1 `/tmp/sd-kube-chart/refactor-quantity-time/evidence/` 最小 fixture：装载真实 `templates/base/*`，执行 `base.quantity` `generic` 接受矩阵（`1`、`1.`、`.5`、`1.2345`、`+1`、`-1`、`01Gi`、`500m`、`1k`、`1E`、`1Ki`、`1e3`、`1E-3`、`1e3.5`）与拒绝矩阵（`.`、`1.2.3`、`1e`、`1e+`、`1e3Ki`、`1GiB`、`1gi`、`abc`、空文本、仅空白、非 string、bool）及分派参数失败，预期符合规格并保留 `[base.quantity.generic]` 与 `[base.quantity]` 前缀；对应 `base.quantity 通用 Quantity 分派`、`通用 Quantity 语法`。
- [x] V2 同一 fixture：执行 `base.time` 整数秒（`300`、`90`、`1.0`、`0`、`-5`）转换、非整数 float 中断、Go duration（`1h30m`、`500ms`、`.5s`、`1.s`、`-1.5h`、`1µs`、`1μs`）与 RFC3339（含小数秒与偏移）原样返回、非法输入中断，预期输出与 `[base.time]` 前缀符合规格；对应 `base.time 的整数秒、Duration 与 Time 校验`。
- [x] V3 同一 fixture：装载真实 `definitions.metricTarget` 与 `definitions.hpaScalingRules` 及其真实依赖，渲染 Quantity 字段，预期经 `base.quantity` `generic` 校验并保留原文本，行为与切换前一致；对应 `base.quantity 通用 Quantity 分派`。
- [x] V4 静态核对：`templates/` 中不存在 `definitions.quantity` 定义与调用残留，`base.quantity` 既有类别与 `base.quantity.ge` 保持不变；对应 `base.quantity 通用 Quantity 分派` 与 Decision `保持既有类别与整数秒入口`。
