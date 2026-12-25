{{- /*
  渲染 LoxiURL spec 字段片段。

  行为 (按 CRD schema 字段顺序):
    - loxiURL (string, 必填): loxilb 地址或 URL，缺失、空或仅空白时中断。
    - type (string, 可选): 类型枚举 cidrpool、hostcidr，非空时大小写不敏感归一化后输出，非法值中断。
    - zone (string, 可选): 区域，非空时输出。

  边界: 只输出 spec 字段片段，不输出 spec 外层键；未知字段忽略；非法类型或非法枚举中断渲染。

  入参: LoxiURL 上下文 map。

  返回值: LoxiURLSpec 的 YAML 字段片段。

  示例:
    {{- include "loxilb.loxiURLSpec" (dict "loxiURL" "http://10.10.10.1:11111") }}
*/ -}}
{{- define "loxilb.loxiURLSpec" -}}
  {{- /* loxiURL（string, 必填）: loxilb 地址或 URL。 */ -}}
  {{- $loxiURL := include "base.string.normalize" (include "base.get" (list . "loxiURL" (dict "required" true))) | trim }}
  {{- if not $loxiURL }}
    {{- fail "[loxilb.loxiURLSpec] loxiURL: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "loxiURL" $loxiURL "quote") }}

  {{- /* type（string, 可选）: 类型，枚举 cidrpool、hostcidr。 */ -}}
  {{- $typeAllows := list "cidrpool" "hostcidr" }}
  {{- $type := include "base.string.normalize" (include "base.get" (list . "type")) | trim }}
  {{- if $type }}
    {{- if not (has (lower $type) $typeAllows) }}
      {{- fail (printf "[loxilb.loxiURLSpec] type: must be one of cidrpool, hostcidr, got '%s'" $type) }}
    {{- end }}
    {{- $type = include "base.string.enum" (list $type $typeAllows) }}
    {{- include "base.field" (list "type" $type "base.string" $typeAllows) }}
  {{- end }}

  {{- /* zone（string, 可选）: 区域。 */ -}}
  {{- $zone := include "base.string.normalize" (include "base.get" (list . "zone")) | trim }}
  {{- if $zone }}
    {{- include "base.field" (list "zone" $zone "quote") }}
  {{- end }}
{{- end }}
