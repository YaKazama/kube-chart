{{- /*
  渲染 ASPathLength 字段片段。

  行为 (按 CRD schema 字段顺序):
    - operator (string, 可选): 比较操作符，非空时输出。
    - value (integer, 可选): 长度值，非空时输出。

  边界: 只输出当前层字段片段；未知字段忽略；无有效字段时输出空字符串；非法类型中断渲染。

  入参: ASPathLength map。

  返回值: ASPathLength 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "loxilb.definitions.asPathLength" (dict "operator" "ge" "value" 2) }}
*/ -}}
{{- define "loxilb.definitions.asPathLength" -}}
  {{- /* operator（string, 可选）: 比较操作符。 */ -}}
  {{- $operator := include "base.string.normalize" (include "base.get" (list . "operator")) | trim }}
  {{- if $operator }}
    {{- include "base.field" (list "operator" $operator "quote") }}
  {{- end }}

  {{- /* value（integer, 可选）: 长度值。 */ -}}
  {{- $_valueRaw := include "base.get" (list . "value") }}
  {{- if $_valueRaw }}
    {{- $value := int (include "base.scalar.int" $_valueRaw) }}
    {{- include "base.field" (list "value" $value "base.int") }}
  {{- end }}
{{- end }}
