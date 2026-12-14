{{- /*
  渲染 Kubernetes PodDisruptionBudgetSpec 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - maxUnavailable (IntOrString, 可选): 与 minAvailable 恰好设置一个；接受非负整数、无小数数值、纯整数字符串与 0%-100% 百分比，等价于 0 的取值合法；其他形态中断。
    - minAvailable (IntOrString, 可选): 与 maxUnavailable 恰好设置一个；取值规则与 maxUnavailable 相同。
    - selector (LabelSelector, 可选): 缺失、null 或空字符串时不输出；显式空 map 输出空选择器，表示选择命名空间内全部 Pod；非空 map 委托 definitions.labelSelector。
    - unhealthyPodEvictionPolicy (string, 可选): 大小写不敏感归一化为 AlwaysAllow 或 IfHealthyBudget；缺失或 null 时不输出，其他值中断。

  边界:
    - 预算字段恰好设置一个；两者皆缺失或同时设置时中断，不补齐 API 默认值。
    - 只输出 maxUnavailable、minAvailable、selector、unhealthyPodEvictionPolicy，不输出 status。
    - 预算字段复用 APPS.ROLLING_UPDATE.MAX_UNAVAILABLE 校验形态，并经 base.scalar.rollingUpdate 归一化、base.rollingUpdate 渲染；数字输出 integer，百分比保留原文本。
    - definitions.labelSelector 要求非空 matchLabels，因此空选择器由本层直接以 base.map 输出；显式空 map 只读取直接上下文的 selector 判定，别名与字段值统一由 base.get 处理。
    - 除四个字段及其同级别名以外的入参字段静默忽略。

  入参: 上下文 map，可包含以下字段:
    - maxUnavailable            (IntOrString, 可选) 驱逐后允许不可用的最大 Pod 数，与 minAvailable 互斥
    - minAvailable              (IntOrString, 可选) 驱逐后必须可用的最小 Pod 数，与 maxUnavailable 互斥
    - selector                  (LabelSelector, 可选) 受该预算保护的 Pod 选择器
    - unhealthyPodEvictionPolicy (string, 可选)     不健康 Pod 的驱逐策略

  返回值: 可嵌入 PodDisruptionBudget 的 spec 下的 PodDisruptionBudgetSpec YAML 字段片段；非法入参中断渲染。

  示例:
    {{- include "policy.podDisruptionBudgetSpec" (dict "maxUnavailable" "25%" "selector" (dict "matchLabels" (dict "app" "web"))) }}
*/ -}}
{{- define "policy.podDisruptionBudgetSpec" -}}
  {{- $_const := include "base.env" "" | fromYaml }}

  {{- /* maxUnavailable（IntOrString, 可选）: 按 YAML 标量语义归一化后按非负整数或 0%-100% 百分比校验；非法形态中断。 */ -}}
  {{- $maxUnavailable := "" }}
  {{- with include "base.get" (list . "maxUnavailable") | trim }}
    {{- $maxUnavailable = include "base.scalar.rollingUpdate" . }}
    {{- if not (mustRegexMatch $_const.APPS.ROLLING_UPDATE.MAX_UNAVAILABLE $maxUnavailable) }}
      {{- fail (printf "[policy.podDisruptionBudgetSpec] maxUnavailable: must be a non-negative integer or a 0%%-100%% percentage, got '%s'" $maxUnavailable) }}
    {{- end }}
  {{- end }}

  {{- /* minAvailable（IntOrString, 可选）: 按 YAML 标量语义归一化后按非负整数或 0%-100% 百分比校验；非法形态中断。 */ -}}
  {{- $minAvailable := "" }}
  {{- with include "base.get" (list . "minAvailable") | trim }}
    {{- $minAvailable = include "base.scalar.rollingUpdate" . }}
    {{- if not (mustRegexMatch $_const.APPS.ROLLING_UPDATE.MAX_UNAVAILABLE $minAvailable) }}
      {{- fail (printf "[policy.podDisruptionBudgetSpec] minAvailable: must be a non-negative integer or a 0%%-100%% percentage, got '%s'" $minAvailable) }}
    {{- end }}
  {{- end }}

  {{- /* 预算字段互斥: 两者皆缺失或同时设置时中断。 */ -}}
  {{- if and $maxUnavailable $minAvailable }}
    {{- fail "[policy.podDisruptionBudgetSpec] maxUnavailable: must not be set together with minAvailable" }}
  {{- end }}
  {{- if and (not $maxUnavailable) (not $minAvailable) }}
    {{- fail "[policy.podDisruptionBudgetSpec] maxUnavailable: exactly one of maxUnavailable and minAvailable must be set" }}
  {{- end }}

  {{- with $maxUnavailable }}
    {{- include "base.field" (list "maxUnavailable" . "base.rollingUpdate") }}
  {{- end }}

  {{- with $minAvailable }}
    {{- include "base.field" (list "minAvailable" . "base.rollingUpdate") }}
  {{- end }}

  {{- /* selector（LabelSelector, 可选）: 缺失、null 或空字符串时不输出；显式空 map 输出空选择器，表示选择命名空间内全部 Pod；非空 map 委托 definitions.labelSelector，其输出恒为非空 map，只检查解析错误；非 map 时中断。 */ -}}
  {{- $selector := include "base.get" (list . "selector") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $selector) "true" }}
    {{- fail "[policy.podDisruptionBudgetSpec] selector: must be object type" }}
  {{- end }}
  {{- if $selector }}
    {{- $selector = include "definitions.labelSelector" $selector | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $selector) "true" }}
      {{- fail "[policy.podDisruptionBudgetSpec] selector: definitions.labelSelector returned invalid YAML" }}
    {{- end }}
  {{- end }}
  {{- if or $selector (kindIs "map" .selector) }}
    {{- include "base.field" (list "selector" $selector "base.map") }}
  {{- end }}

  {{- /* unhealthyPodEvictionPolicy（string, 可选）: 大小写不敏感归一化为 AlwaysAllow 或 IfHealthyBudget；缺失或 null 时不输出。 */ -}}
  {{- $unhealthyPodEvictionPolicy := include "base.string.normalize" (include "base.get" (list . "unhealthyPodEvictionPolicy")) | trim }}
  {{- $unhealthyPodEvictionPolicyAllows := list "AlwaysAllow" "IfHealthyBudget" }}
  {{- if $unhealthyPodEvictionPolicy }}
    {{- $unhealthyPodEvictionPolicy = include "base.string.enum" (list $unhealthyPodEvictionPolicy $unhealthyPodEvictionPolicyAllows) }}
    {{- include "base.field" (list "unhealthyPodEvictionPolicy" $unhealthyPodEvictionPolicy "" $unhealthyPodEvictionPolicyAllows) }}
  {{- end }}
{{- end }}
