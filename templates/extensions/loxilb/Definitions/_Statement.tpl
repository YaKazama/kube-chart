{{- /*
  渲染 Statement 字段片段。

  行为 (按 CRD schema 字段顺序):
    - name (string, 可选): 语句名称，非空时输出。
    - conditions (StatementConditions, 可选): 委托 loxilb.definitions.statementConditions。
    - actions (StatementActions, 可选): 委托 loxilb.definitions.statementActions。

  边界: 只输出当前层字段片段；未知字段忽略；无有效字段时输出空字符串；非法对象或下游解析失败时中断渲染。

  入参: Statement map。

  返回值: Statement 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "loxilb.definitions.statement" (dict "name" "statement" "actions" (dict "routeDisposition" "accept-route")) }}
*/ -}}
{{- define "loxilb.definitions.statement" -}}
  {{- /* name（string, 可选）: 语句名称。 */ -}}
  {{- $name := include "base.string.normalize" (include "base.get" (list . "name")) | trim }}
  {{- if $name }}
    {{- include "base.field" (list "name" $name "quote") }}
  {{- end }}

  {{- /* conditions（StatementConditions, 可选）: 匹配条件。 */ -}}
  {{- $_conditionsParsed := include "base.get" (list . "conditions") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_conditionsParsed) "true" }}
    {{- fail "[loxilb.definitions.statement] conditions: must be object type" }}
  {{- end }}
  {{- if $_conditionsParsed }}
    {{- $_conditions := include "loxilb.definitions.statementConditions" $_conditionsParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_conditions) "true" }}
      {{- fail "[loxilb.definitions.statement] conditions: loxilb.definitions.statementConditions returned invalid YAML" }}
    {{- end }}
    {{- if $_conditions }}
      {{- include "base.field" (list "conditions" $_conditions "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* actions（StatementActions, 可选）: 动作。 */ -}}
  {{- $_actionsParsed := include "base.get" (list . "actions") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_actionsParsed) "true" }}
    {{- fail "[loxilb.definitions.statement] actions: must be object type" }}
  {{- end }}
  {{- if $_actionsParsed }}
    {{- $_actions := include "loxilb.definitions.statementActions" $_actionsParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_actions) "true" }}
      {{- fail "[loxilb.definitions.statement] actions: loxilb.definitions.statementActions returned invalid YAML" }}
    {{- end }}
    {{- if $_actions }}
      {{- include "base.field" (list "actions" $_actions "base.map") }}
    {{- end }}
  {{- end }}
{{- end }}
