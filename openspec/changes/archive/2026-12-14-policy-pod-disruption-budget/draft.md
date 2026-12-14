---
change-id: policy-pod-disruption-budget
updated_at: "2026-12-14T10:34:13Z"
---

# policy.podDisruptionBudget

## 目标

- 在 `templates/api-resources/Policy` 下从 0 开始实现 `policy/v1` PodDisruptionBudget 资源模板，以及其后续全部结构模板，使父 Chart 可通过命名模板渲染单个 PodDisruptionBudget。
- 模板归属 `templates/api-resources` 资源层，按官方文档字段顺序渲染。

## 需求

- 提供 `policy.podDisruptionBudget` 命名模板，渲染 `policy/v1` PodDisruptionBudget 资源。
- 按 K8s API 官方文档字段顺序渲染 `PodDisruptionBudgetSpec`：`maxUnavailable`、`minAvailable`、`selector`、`unhealthyPodEvictionPolicy`。
- `maxUnavailable` 与 `minAvailable` 为 IntOrString，两者恰好设置一个；两者皆缺失或同时设置时中断渲染。
- IntOrString 接受非负整数、无小数数值、纯整数字符串与 `0%`–`100%` 百分比；负数、超过 100% 的百分比与其他形态中断。
- `selector` 缺失、`null` 或空字符串时省略；调用方上下文直接提供的显式空 map 输出 `selector` 字段且内容为空 map，表示选择命名空间内全部 Pod；非空对象委托 `definitions.labelSelector`。
- `unhealthyPodEvictionPolicy` 缺失、`null` 或空字符串时省略，由 API 使用 `IfHealthyBudget` 默认行为；输入大小写不敏感归一化为 `AlwaysAllow` 或 `IfHealthyBudget`，其他值中断。
- 枚举值、校验与归一化处理以官方文档和 `openspec/rules/` 为准。

## 期望输入格式

<!-- 只填写用户明确指定的本次特殊限制。 -->

## 约束

- 仅使用 Helm 内置函数、Go Template、Sprig 与 Helm 特有函数。
- 字段语义与类型以本地镜像 `openspec/references/kubernetes-api-v1.36.html` 的 policy/v1 PodDisruptionBudget 段落为准。
- IntOrString 复用既有取值、校验与渲染能力及 `APPS.ROLLING_UPDATE.MAX_UNAVAILABLE` 常量，不新增重复常量。
- `selector` 复用 `definitions.labelSelector`；`metadata` 复用 `definitions.objectMeta`。
- 模板实现遵循 `openspec/rules/helm-templates.md`；不虚构字段、枚举或默认值。

## 非目标

- 不处理 `PodDisruptionBudgetStatus` 相关的模板与内容。
- 不处理 `Eviction`：官方文档未将其列入 Policy 组。
- 不修改 PodDisruptionBudget 之外其他资源组的模板。

## 验收

- `policy.podDisruptionBudget` 可在最小 application Chart 中通过 `helm template` 渲染出合法 PodDisruptionBudget YAML。
- 渲染字段顺序与官方文档一致，枚举值、校验与归一化行为符合官方文档和 openspec 规则。
- `minAvailable` 与 `maxUnavailable` 皆缺失或同时设置时，以明确的 `fail` 消息中断。
- IntOrString 合法边界（`0`、`100%`、纯整数字符串）渲染成功；负数与超过 100% 的百分比中断。
- `selector` 由调用方上下文直接提供且为显式空 map 时输出 `selector` 字段且内容为空 map；缺失、`null` 或空字符串时不输出 `selector`；仅在 `.Values` 提供的空 map 视为未设置。
- `unhealthyPodEvictionPolicy` 的大小写变体归一化为官方拼写，非法值中断。
- 缺少 `name` 时渲染中断，失败信息包含 `name`。
- 非法输入在渲染阶段以明确的 `fail` 消息终止。

## 开放问题

- 无。
