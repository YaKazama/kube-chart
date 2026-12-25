{{- /*
  渲染 BGPPolicyDefinitionService spec 字段片段。

  行为 (按 CRD schema 字段顺序):
    - name (string, 可选): 策略名称，非空时输出。
    - statements (Statement array, 可选): 逐项委托 loxilb.definitions.statement，空项省略。

  边界: 只输出 spec 字段片段，不输出 spec 外层键；未知字段忽略；无有效字段时输出空字符串；非数组、元素类型非法或下游解析失败时中断渲染。

  入参: BGPPolicyDefinitionService 上下文 map。

  返回值: BGPPolicyDefinitionServiceSpec 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "loxilb.bgpPolicyDefinitionServiceSpec" (dict "name" "poltest" "statements" (list (dict "name" "statement"))) }}
*/ -}}
{{- define "loxilb.bgpPolicyDefinitionServiceSpec" -}}
  {{- /* name（string, 可选）: 策略名称。 */ -}}
  {{- $name := include "base.string.normalize" (include "base.get" (list . "name")) | trim }}
  {{- if $name }}
    {{- include "base.field" (list "name" $name "quote") }}
  {{- end }}

  {{- /* statements（Statement array, 可选）: 策略语句列表。 */ -}}
  {{- $_statementsParsed := include "base.get" (list . "statements") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_statementsParsed) "true" }}
    {{- fail "[loxilb.bgpPolicyDefinitionServiceSpec] statements: must be array type" }}
  {{- end }}
  {{- $statements := list }}
  {{- range $index, $_item := $_statementsParsed }}
    {{- if not (kindIs "map" $_item) }}
      {{- fail (printf "[loxilb.bgpPolicyDefinitionServiceSpec] statements[%d]: must be object type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
    {{- $_rendered := include "loxilb.definitions.statement" $_item | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail (printf "[loxilb.bgpPolicyDefinitionServiceSpec] statements[%d]: loxilb.definitions.statement returned invalid YAML" $index) }}
    {{- end }}
    {{- if $_rendered }}
      {{- $statements = mustAppend $statements $_rendered }}
    {{- end }}
  {{- end }}
  {{- if $statements }}
    {{- include "base.field" (list "statements" $statements "base.slice") }}
  {{- end }}
{{- end }}
