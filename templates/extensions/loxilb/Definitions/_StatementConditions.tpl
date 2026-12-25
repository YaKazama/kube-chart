{{- /*
  渲染 StatementConditions 字段片段。

  行为 (按 CRD schema 字段顺序):
    - bgpConditions (BGPConditions, 可选): 委托 loxilb.definitions.bgpConditions。
    - matchNeighborSet (MatchNeighborSet, 可选): 委托 loxilb.definitions.matchNeighborSet。
    - matchPrefixSet (MatchPrefixSet, 可选): 委托 loxilb.definitions.matchPrefixSet。

  边界: 只输出当前层字段片段；未知字段忽略；无有效字段时输出空字符串；非法对象或下游解析失败时中断渲染。

  入参: StatementConditions map。

  返回值: StatementConditions 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "loxilb.definitions.statementConditions" (dict "matchPrefixSet" (dict "matchSetOption" "any" "prefixSet" "ps1")) }}
*/ -}}
{{- define "loxilb.definitions.statementConditions" -}}
  {{- /* bgpConditions（BGPConditions, 可选）: BGP 条件。 */ -}}
  {{- $_bgpConditionsParsed := include "base.get" (list . "bgpConditions") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_bgpConditionsParsed) "true" }}
    {{- fail "[loxilb.definitions.statementConditions] bgpConditions: must be object type" }}
  {{- end }}
  {{- if $_bgpConditionsParsed }}
    {{- $_bgpConditions := include "loxilb.definitions.bgpConditions" $_bgpConditionsParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_bgpConditions) "true" }}
      {{- fail "[loxilb.definitions.statementConditions] bgpConditions: loxilb.definitions.bgpConditions returned invalid YAML" }}
    {{- end }}
    {{- if $_bgpConditions }}
      {{- include "base.field" (list "bgpConditions" $_bgpConditions "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* matchNeighborSet（MatchNeighborSet, 可选）: 邻居集合匹配。 */ -}}
  {{- $_matchNeighborSetParsed := include "base.get" (list . "matchNeighborSet") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_matchNeighborSetParsed) "true" }}
    {{- fail "[loxilb.definitions.statementConditions] matchNeighborSet: must be object type" }}
  {{- end }}
  {{- if $_matchNeighborSetParsed }}
    {{- $_matchNeighborSet := include "loxilb.definitions.matchNeighborSet" $_matchNeighborSetParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_matchNeighborSet) "true" }}
      {{- fail "[loxilb.definitions.statementConditions] matchNeighborSet: loxilb.definitions.matchNeighborSet returned invalid YAML" }}
    {{- end }}
    {{- if $_matchNeighborSet }}
      {{- include "base.field" (list "matchNeighborSet" $_matchNeighborSet "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* matchPrefixSet（MatchPrefixSet, 可选）: 前缀集合匹配。 */ -}}
  {{- $_matchPrefixSetParsed := include "base.get" (list . "matchPrefixSet") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_matchPrefixSetParsed) "true" }}
    {{- fail "[loxilb.definitions.statementConditions] matchPrefixSet: must be object type" }}
  {{- end }}
  {{- if $_matchPrefixSetParsed }}
    {{- $_matchPrefixSet := include "loxilb.definitions.matchPrefixSet" $_matchPrefixSetParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_matchPrefixSet) "true" }}
      {{- fail "[loxilb.definitions.statementConditions] matchPrefixSet: loxilb.definitions.matchPrefixSet returned invalid YAML" }}
    {{- end }}
    {{- if $_matchPrefixSet }}
      {{- include "base.field" (list "matchPrefixSet" $_matchPrefixSet "base.map") }}
    {{- end }}
  {{- end }}
{{- end }}
