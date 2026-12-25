{{- /*
  渲染 PrefixListItem 字段片段。

  行为 (按 CRD schema 字段顺序):
    - ipPrefix (string, 可选): 前缀地址，非空时输出。
    - masklengthRange (string, 可选): 掩码长度范围，非空时输出。

  边界: 只输出当前层字段片段；未知字段忽略；无有效字段时输出空字符串；非法类型中断渲染。

  入参: PrefixListItem map。

  返回值: PrefixListItem 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "loxilb.definitions.prefixListItem" (dict "ipPrefix" "192.168.0.0/16" "masklengthRange" "16..24") }}
*/ -}}
{{- define "loxilb.definitions.prefixListItem" -}}
  {{- /* ipPrefix（string, 可选）: 前缀地址。 */ -}}
  {{- $ipPrefix := include "base.string.normalize" (include "base.get" (list . "ipPrefix")) | trim }}
  {{- if $ipPrefix }}
    {{- include "base.field" (list "ipPrefix" $ipPrefix "quote") }}
  {{- end }}

  {{- /* masklengthRange（string, 可选）: 掩码长度范围。 */ -}}
  {{- $masklengthRange := include "base.string.normalize" (include "base.get" (list . "masklengthRange")) | trim }}
  {{- if $masklengthRange }}
    {{- include "base.field" (list "masklengthRange" $masklengthRange "quote") }}
  {{- end }}
{{- end }}
