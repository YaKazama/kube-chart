{{- /*
  渲染 DefaultGateway 字段片段。

  行为:
    - addressFamily (string, 必填): 默认网关地址族枚举 ipv4、ipv6，大小写不敏感归一化为官方拼写。

  边界:
    - 只输出 DefaultGateway 字段片段，不输出外层结构；未知字段忽略。
    - addressFamily 缺失、为空或不在允许枚举内时中断渲染。
    - 本模板失败消息使用 [cilium.definitions.defaultGateway] 前缀；委托 base.* 时保留其自身前缀。

  入参: DefaultGateway map。

  返回值: DefaultGateway 的 YAML 字段片段。

  示例:
    {{- include "cilium.definitions.defaultGateway" (dict "addressFamily" "ipv4") }}
*/ -}}
{{- define "cilium.definitions.defaultGateway" -}}
  {{- $addressFamilyAllows := list "ipv4" "ipv6" }}

  {{- /* addressFamily（string, 必填）: 默认网关地址族。 */ -}}
  {{- $addressFamily := include "base.string.normalize" (include "base.get" (list . "addressFamily" (dict "required" true))) | trim }}
  {{- if not $addressFamily }}
    {{- fail "[cilium.definitions.defaultGateway] addressFamily: required field is missing or empty" }}
  {{- end }}
  {{- if not (has (lower $addressFamily) $addressFamilyAllows) }}
    {{- fail (printf "[cilium.definitions.defaultGateway] addressFamily: must be one of ipv4, ipv6, got '%s'" $addressFamily) }}
  {{- end }}
  {{- $addressFamily = include "base.string.enum" (list $addressFamily $addressFamilyAllows) }}
  {{- include "base.field" (list "addressFamily" $addressFamily "base.string" $addressFamilyAllows) }}
{{- end }}
