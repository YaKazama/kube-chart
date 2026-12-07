# definitions.taint 任务

## 实施

- [x] T1 `templates/base/_env.tpl`：更新 `K8S.TIME` 常量值，使其同时匹配既有 Go duration（含 `µs`/`μs`）与 RFC3339 时间戳；对应 `Decision: 时间正则扩展`。
- [x] T2 `templates/base/_k8s.tpl`：更新 `base.time` 的紧邻契约注释（兼容 `metav1.Time` 与 `metav1.Duration`），将两处 `duration (int .)` 改为 `duration (int64 .)`，并对非整数 `float64` 中断；对应 `Decision: 时间正则扩展`、`Decision: base.time 整数转换修正`。
- [x] T3 `templates/api-resources/Definitions/_Taint.tpl`：新增 `definitions.taint`，按 `effect`、`key`、`timeAdded`、`value` 顺序渲染，并实现必填、枚举归一化、可选字段省略与 `base.time` 委托；对应 `Decision: 模板位置与字段顺序`、`Decision: 必填字段与空值处理`、`Decision: effect 枚举归一化`、`Decision: timeAdded 标量解码与时间校验`。

## 验证

- [x] V1 `/tmp/sd-kube-chart/` `base.time` 场景：加载真实 `_env.tpl` 与 `_k8s.tpl`，验证 RFC3339（含小数秒与偏移）、Go duration（含 `µs`/`μs`）、整数秒、整数文本、非整数数字与非法字符串；对应 `Decision: 时间正则扩展`、`Decision: base.time 整数转换修正`。
- [x] V2 `/tmp/sd-kube-chart/` `definitions.taint` 有效输入：加载真实 `_Taint.tpl` 与基础模板，验证最小输入、完整输入、可选字段空值与未声明字段忽略；对应 `Decision: 模板位置与字段顺序`、`Decision: timeAdded 标量解码与时间校验`。
- [x] V3 `/tmp/sd-kube-chart/` `definitions.taint` 失败输入：加载真实 `_Taint.tpl` 与基础模板，验证空 map、缺失或空白 `effect`/`key`、非法 `effect` 与非法 `timeAdded` 均中断；对应 `Decision: 必填字段与空值处理`、`Decision: effect 枚举归一化`。
- [x] V4 `/tmp/sd-kube-chart/` `core.nodeSpec` 集成：加载真实 `_NodeSpec.tpl` 与 `_Taint.tpl`，验证 `taints` 缺省、合法项渲染与必填失败；对应 `Decision: 模板位置与字段顺序`。
