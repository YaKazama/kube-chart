# definitions.affinity 原生输入兼容任务

## 实施

- [x] T1 `templates/api-resources/Definitions/_Affinity.tpl`：删除 `definitions.affinity.schedulingTerm`，将 `definitions.affinity` 收敛为只解析三个子结构 map 并委托对应模板；对应 `父层纯委托`、`类型与空值边界`。
- [x] T2 `templates/api-resources/Definitions/_NodeAffinity.tpl`：新增 `definitions.nodeAffinity.schedulingValue`，更新 `definitions.nodeAffinity`，由其自行处理长短键、原生与抽象 required/preferred 及术语级冲突；对应 `子结构自管调度键`、`nodeAffinity 原生与抽象归一化`、`类型收口`。
- [x] T3 `templates/api-resources/Definitions/_PodAffinity.tpl`：更新 `definitions.podAffinity`，新增 `definitions.podAffinity.schedulingValue`，由本层处理长短键，`definitions.podAffinity.termList` 与 `definitions.podAffinity.weightedTermList` 改用该辅助模板，并将 `definitions.podAffinity.weightedTerm` 改为 `podAffinityTerm` 与元素级术语字段互斥；对应 `子结构自管调度键`、`pod 术语归一化与冲突`、`类型收口`。
- [x] T4 `templates/api-resources/Definitions/_PodAntiAffinity.tpl`：更新 `definitions.podAntiAffinity`，新增 `definitions.podAntiAffinity.schedulingValue`，由本层处理长短键，`definitions.podAntiAffinity.termList` 与 `definitions.podAntiAffinity.weightedTermList` 改用该辅助模板，并将 `definitions.podAntiAffinity.weightedTerm` 改为 `podAffinityTerm` 与元素级术语字段互斥；对应 `子结构自管调度键`、`pod 术语归一化与冲突`、`类型收口`。
- [x] T5 `templates/api-resources/Definitions/_NodeAffinity.tpl`：更新 `definitions.nodeAffinity.matchList` 的契约注释与示例，使其对应 preferred 元素；对应 `nodeAffinity 原生与抽象归一化`。

## 验证

- [x] V1 `/tmp/sd-kube-chart/` 原生输入：通过 `core.podSpec` 渲染原生 `nodeAffinity`、`podAffinity`、`podAntiAffinity`，确认 `nodeSelectorTerms`、`preference`、`weight`、`podAffinityTerm` 均输出且语义一致。
- [x] V2 `/tmp/sd-kube-chart/` 抽象兼容输入：使用 `preferred`、`required` 短键与元素级 `matchExpressions`、`matchFields`、术语字段，确认输出与等价原生输入一致。
- [x] V3 `/tmp/sd-kube-chart/` 冲突失败输入：分别验证短键与长键并存、`preference` 与元素级匹配字段并存、`podAffinityTerm` 与元素级术语字段并存时 `helm template` 失败且错误包含冲突字段。
- [x] V4 `/tmp/sd-kube-chart/` 类型与空值边界：验证子结构不是 map、`preferred` 或 pod 子结构 `required` 不是 array、`nodeAffinity.required` 为标量时失败，且错误前缀归属对应子结构模板；三个子结构均空时不输出 affinity。
