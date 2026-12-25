{{- /*
  渲染 BGPActions 字段片段。

  行为 (按 CRD schema 字段顺序):
    - setMed (string, 可选): MED 值，非空时输出。
    - setNextHop (string, 可选): 下一跳，非空时输出。
    - setLocalPref (integer, 可选): Local Preference，非空时输出。
    - setCommunity / setExtCommunity / setLargeCommunity (object, 可选): 分别委托 loxilb.definitions.communitySet。
    - setAsPathPrepend (SetAsPathPrepend, 可选): 委托 loxilb.definitions.setAsPathPrepend。

  边界: 只输出当前层字段片段；未知字段忽略；无有效字段时输出空字符串；非法对象或下游解析失败时中断渲染。

  入参: BGPActions map。

  返回值: BGPActions 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "loxilb.definitions.bgpActions" (dict "setMed" "100" "setLocalPref" 200) }}
*/ -}}
{{- define "loxilb.definitions.bgpActions" -}}
  {{- /* setMed（string, 可选）: MED 值。 */ -}}
  {{- $setMed := include "base.string.normalize" (include "base.get" (list . "setMed")) | trim }}
  {{- if $setMed }}
    {{- include "base.field" (list "setMed" $setMed "quote") }}
  {{- end }}

  {{- /* setNextHop（string, 可选）: 下一跳。 */ -}}
  {{- $setNextHop := include "base.string.normalize" (include "base.get" (list . "setNextHop")) | trim }}
  {{- if $setNextHop }}
    {{- include "base.field" (list "setNextHop" $setNextHop "quote") }}
  {{- end }}

  {{- /* setLocalPref（integer, 可选）: Local Preference。 */ -}}
  {{- $_setLocalPrefRaw := include "base.get" (list . "setLocalPref") }}
  {{- if $_setLocalPrefRaw }}
    {{- $setLocalPref := int (include "base.scalar.int" $_setLocalPrefRaw) }}
    {{- include "base.field" (list "setLocalPref" $setLocalPref "base.int") }}
  {{- end }}

  {{- /* setCommunity（object, 可选）: Community 设置。 */ -}}
  {{- $_setCommunityParsed := include "base.get" (list . "setCommunity") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_setCommunityParsed) "true" }}
    {{- fail "[loxilb.definitions.bgpActions] setCommunity: must be object type" }}
  {{- end }}
  {{- if $_setCommunityParsed }}
    {{- $_setCommunity := include "loxilb.definitions.communitySet" $_setCommunityParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_setCommunity) "true" }}
      {{- fail "[loxilb.definitions.bgpActions] setCommunity: loxilb.definitions.communitySet returned invalid YAML" }}
    {{- end }}
    {{- if $_setCommunity }}
      {{- include "base.field" (list "setCommunity" $_setCommunity "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* setExtCommunity（object, 可选）: ExtCommunity 设置。 */ -}}
  {{- $_setExtCommunityParsed := include "base.get" (list . "setExtCommunity") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_setExtCommunityParsed) "true" }}
    {{- fail "[loxilb.definitions.bgpActions] setExtCommunity: must be object type" }}
  {{- end }}
  {{- if $_setExtCommunityParsed }}
    {{- $_setExtCommunity := include "loxilb.definitions.communitySet" $_setExtCommunityParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_setExtCommunity) "true" }}
      {{- fail "[loxilb.definitions.bgpActions] setExtCommunity: loxilb.definitions.communitySet returned invalid YAML" }}
    {{- end }}
    {{- if $_setExtCommunity }}
      {{- include "base.field" (list "setExtCommunity" $_setExtCommunity "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* setLargeCommunity（object, 可选）: LargeCommunity 设置。 */ -}}
  {{- $_setLargeCommunityParsed := include "base.get" (list . "setLargeCommunity") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_setLargeCommunityParsed) "true" }}
    {{- fail "[loxilb.definitions.bgpActions] setLargeCommunity: must be object type" }}
  {{- end }}
  {{- if $_setLargeCommunityParsed }}
    {{- $_setLargeCommunity := include "loxilb.definitions.communitySet" $_setLargeCommunityParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_setLargeCommunity) "true" }}
      {{- fail "[loxilb.definitions.bgpActions] setLargeCommunity: loxilb.definitions.communitySet returned invalid YAML" }}
    {{- end }}
    {{- if $_setLargeCommunity }}
      {{- include "base.field" (list "setLargeCommunity" $_setLargeCommunity "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* setAsPathPrepend（SetAsPathPrepend, 可选）: AS Path Prepend 设置。 */ -}}
  {{- $_setAsPathPrependParsed := include "base.get" (list . "setAsPathPrepend") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_setAsPathPrependParsed) "true" }}
    {{- fail "[loxilb.definitions.bgpActions] setAsPathPrepend: must be object type" }}
  {{- end }}
  {{- if $_setAsPathPrependParsed }}
    {{- $_setAsPathPrepend := include "loxilb.definitions.setAsPathPrepend" $_setAsPathPrependParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_setAsPathPrepend) "true" }}
      {{- fail "[loxilb.definitions.bgpActions] setAsPathPrepend: loxilb.definitions.setAsPathPrepend returned invalid YAML" }}
    {{- end }}
    {{- if $_setAsPathPrepend }}
      {{- include "base.field" (list "setAsPathPrepend" $_setAsPathPrepend "base.map") }}
    {{- end }}
  {{- end }}
{{- end }}
