{{- /*
  渲染 gateway.networking.k8s.io/v1 的 ForwardBodyConfig 字段片段。

  行为 (按 API 字段顺序):
    - maxSize (integer，可选): 不小于 0 的整数，显式 0 必须输出；缺失、null 或空白时省略。

  边界: 只接收 ForwardBodyConfig 对象 map；非整数、负数或小数时中断。
  入参: ForwardBodyConfig 对象 map，可包含 maxSize。
  返回值: 不含父键的 ForwardBodyConfig YAML 字段片段；全部字段为空时返回空内容。

  示例:
    {{- include "gateway-api.definitions.forwardBodyConfig" (dict "maxSize" 0) }}
*/ -}}
{{- define "gateway-api.definitions.forwardBodyConfig" -}}
  {{- /* maxSize（integer，可选）: 不小于 0 的整数，显式 0 保留。 */ -}}
  {{- $_maxSizeRaw := include "base.get" (list . "maxSize") }}
  {{- $maxSizeText := include "base.scalar.int" (trim $_maxSizeRaw) }}
  {{- if ne $maxSizeText "" }}
    {{- $maxSize := int (include "base.int.range" (list (int $maxSizeText) 0)) }}
    {{- include "base.field" (list "maxSize" $maxSize "base.int") }}
  {{- end }}
{{- end }}
