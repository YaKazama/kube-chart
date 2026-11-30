# 收束 affinity 模板的同构重复任务

## 实施

- [x] T1 `templates/base/_k8s.tpl`：新增 `base.schedulingValue`、`base.arrayField`、`base.weightField`、`base.termField` 及紧邻中文契约注释；四个 helper 只返回数据、不调用 `base.field`，且不引用 `definitions.*`。对应 `Decision: 短/长键折叠下沉 base`、`Decision: 术语数组渲染下沉 base`、`Decision: 权重字段与术语字段下沉 base`。
- [x] T2 `templates/api-resources/Definitions/_WeightedPodAffinityTerm.tpl`：新增 `definitions.weightedPodAffinityTerm.normalize`；`definitions.weightedPodAffinityTerm` 改为按 `podAffinityTerm`、`weight` 顺序调用 `base.termField`、`base.weightField`，并用 `base.field` 渲染返回数据；同步契约注释。对应 `Decision: pod preferred 元素归一化留在 Definitions`、`Decision: 权重字段与术语字段下沉 base`。
- [x] T3 `templates/api-resources/Definitions/_PreferredSchedulingTerm.tpl`：`definitions.preferredSchedulingTerm` 改为按 `weight`、`preference` 顺序调用 `base.weightField`、`base.termField`，并用 `base.field` 渲染返回数据；同步契约注释。对应 `Decision: 权重字段与术语字段下沉 base`。
- [x] T4 `templates/api-resources/Definitions/_NodeAffinity.tpl`：`definitions.nodeAffinity` 改用 `base.schedulingValue`；删除 `definitions.nodeAffinity.schedulingValue`；同步契约注释。对应 `Decision: 短/长键折叠下沉 base`、`Decision: 删除旧 helper 并收敛调用点`。
- [x] T5 `templates/api-resources/Definitions/_PodAffinity.tpl`：`definitions.podAffinity` 改用 `base.arrayField` 获取数组数据，preferred 传入 `definitions.weightedPodAffinityTerm.normalize`、required 不传，并用 `base.field` 渲染返回数据；删除 `definitions.podAffinity.schedulingValue`、`definitions.podAffinity.termList`、`definitions.podAffinity.weightedTermList`、`definitions.podAffinity.weightedTerm`；同步契约注释。对应 `Decision: 术语数组渲染下沉 base`、`Decision: 删除旧 helper 并收敛调用点`。
- [x] T6 `templates/api-resources/Definitions/_PodAntiAffinity.tpl`：`definitions.podAntiAffinity` 改用 `base.arrayField` 获取数组数据，preferred 传入 `definitions.weightedPodAffinityTerm.normalize`、required 不传，并用 `base.field` 渲染返回数据；删除 `definitions.podAntiAffinity.schedulingValue`、`definitions.podAntiAffinity.termList`、`definitions.podAntiAffinity.weightedTermList`、`definitions.podAntiAffinity.weightedTerm`；同步契约注释。对应 `Decision: 术语数组渲染下沉 base`、`Decision: 删除旧 helper 并收敛调用点`。

## 验证

- [x] V1 `nodeAffinity`：在 `/tmp/sd-kube-chart/` 新建最小 application Chart，加载仓库真实 `base.*` 与 `definitions.*`，覆盖 preferred/required 短键与长键、元素级 `matchExpressions`/`matchFields`、原生 `preference`，执行 `helm template`；预期输出与收束前一致，冲突、类型与必填失败条件不变。
- [x] V2 `podAffinity` 与 `podAntiAffinity`：在同一最小 Chart 中覆盖 preferred/required 短键与长键、原生 `podAffinityTerm`、元素级术语字段、同级 `*Alias`，并分别触发术语字段非数组、元素非 map、归一化冲突与子模板非法 YAML；预期输出与收束前一致，失败消息前缀为对应 owner 模板名并包含字段路径。
- [x] V3 `preferredSchedulingTerm` 与 `weightedPodAffinityTerm`：在同一最小 Chart 中覆盖成功输出、weight 缺失/非整数/超出 1-100、术语不是 map、子模板返回非法 YAML；预期失败条件与消息前缀不变，`weight` 与术语字段顺序保持。
- [x] V4 静态检查：确认九个旧 helper 名称无残留、`templates/base/_k8s.tpl` 新增 helper 不调用 `base.field` 且不出现 `definitions.` 引用、字段渲染只出现在 `definitions.*` 消费方、include 图无回环。
- [x] V5 `core.podSpec` 端到端：在同一最小 Chart 中通过 `core.podSpec` 注入 `containers`、nodeAffinity、podAffinity、podAntiAffinity，执行 `helm template`；预期完整渲染且无新增失败。
