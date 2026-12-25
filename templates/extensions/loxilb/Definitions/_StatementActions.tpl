{{- /*
  渲染 StatementActions 字段片段。

  行为 (按 CRD schema 字段顺序):
    - routeDisposition (string, 可选): 路由处置，非空时输出。
    - bgpActions (BGPActions, 可选): 委托 loxilb.definitions.bgpActions。

  边界: 只输出当前层字段片段；未知字段忽略；无有效字段时输出空字符串；非法对象或下游解析失败时中断渲染。

  入参: StatementActions map。

  返回值: StatementActions 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "loxilb.definitions.statementActions" (dict "routeDisposition" "accept-route") }}
*/ -}}
{{- define "loxilb.definitions.statementActions" -}}
  {{- /* routeDisposition（string, 可选）: 路由处置。 */ -}}
  {{- $routeDisposition := include "base.string.normalize" (include "base.get" (list . "routeDisposition")) | trim }}
  {{- if $routeDisposition }}
    {{- include "base.field" (list "routeDisposition" $routeDisposition "quote") }}
  {{- end }}

  {{- /* bgpActions（BGPActions, 可选）: BGP 动作。 */ -}}
  {{- $_bgpActionsParsed := include "base.get" (list . "bgpActions") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_bgpActionsParsed) "true" }}
    {{- fail "[loxilb.definitions.statementActions] bgpActions: must be object type" }}
  {{- end }}
  {{- if $_bgpActionsParsed }}
    {{- $_bgpActions := include "loxilb.definitions.bgpActions" $_bgpActionsParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_bgpActions) "true" }}
      {{- fail "[loxilb.definitions.statementActions] bgpActions: loxilb.definitions.bgpActions returned invalid YAML" }}
    {{- end }}
    {{- if $_bgpActions }}
      {{- include "base.field" (list "bgpActions" $_bgpActions "base.map") }}
    {{- end }}
  {{- end }}
{{- end }}
