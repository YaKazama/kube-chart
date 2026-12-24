{{- /*
  渲染 CiliumBGPTimers 字段片段。

  行为 (按 CRD schema 字段顺序):
    - connectRetryTimeSeconds (integer, 可选): 连接重试时间，范围 1–2147483647。
    - holdTimeSeconds (integer, 可选): 保持时间，范围 3–65535。
    - keepAliveTimeSeconds (integer, 可选): 保活时间，范围 1–65535。

  边界:
    - keepAliveTimeSeconds 不得大于 holdTimeSeconds；未设置字段按 API 默认值（90/30）参与有效值比较，默认值不注入输出。
    - 只输出 timers 字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - 数值越界或 CEL 约束违例时中断渲染；本模板失败消息使用 [cilium.definitions.bgpTimers] 前缀；委托 base.* 时保留其自身前缀。

  入参: CiliumBGPTimers map。

  返回值: CiliumBGPTimers 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "cilium.definitions.bgpTimers" (dict "holdTimeSeconds" 90 "keepAliveTimeSeconds" 30) }}
*/ -}}
{{- define "cilium.definitions.bgpTimers" -}}
  {{- /* connectRetryTimeSeconds（integer, 可选）: 连接重试时间，范围 1–2147483647。 */ -}}
  {{- $connectRetryTimeSeconds := include "base.scalar.int" (include "base.get" (list . "connectRetryTimeSeconds" (dict "allowEmpty" false))) }}
  {{- if ne $connectRetryTimeSeconds "" }}
    {{- include "base.field" (list "connectRetryTimeSeconds" (int (include "base.int.range" (list (int $connectRetryTimeSeconds) 1 2147483647))) "base.int") }}
  {{- end }}

  {{- /* holdTimeSeconds（integer, 可选）: 保持时间，范围 3–65535。 */ -}}
  {{- $holdTimeSeconds := include "base.scalar.int" (include "base.get" (list . "holdTimeSeconds" (dict "allowEmpty" false))) }}
  {{- $holdEffective := 90 }}
  {{- if ne $holdTimeSeconds "" }}
    {{- $holdEffective = int (include "base.int.range" (list (int $holdTimeSeconds) 3 65535)) }}
    {{- include "base.field" (list "holdTimeSeconds" $holdEffective "base.int") }}
  {{- end }}

  {{- /* keepAliveTimeSeconds（integer, 可选）: 保活时间，范围 1–65535；不得大于 holdTimeSeconds，未设置时按 API 默认值参与比较。 */ -}}
  {{- $keepAliveTimeSeconds := include "base.scalar.int" (include "base.get" (list . "keepAliveTimeSeconds" (dict "allowEmpty" false))) }}
  {{- $keepAliveEffective := 30 }}
  {{- if ne $keepAliveTimeSeconds "" }}
    {{- $keepAliveEffective = int (include "base.int.range" (list (int $keepAliveTimeSeconds) 1 65535)) }}
  {{- end }}
  {{- if gt $keepAliveEffective $holdEffective }}
    {{- fail (printf "[cilium.definitions.bgpTimers] keepAliveTimeSeconds: must not exceed holdTimeSeconds (%d > %d)" $keepAliveEffective $holdEffective) }}
  {{- end }}
  {{- if ne $keepAliveTimeSeconds "" }}
    {{- include "base.field" (list "keepAliveTimeSeconds" $keepAliveEffective "base.int") }}
  {{- end }}
{{- end }}
