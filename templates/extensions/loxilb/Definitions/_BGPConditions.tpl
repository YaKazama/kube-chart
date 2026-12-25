{{- /*
  渲染 BGPConditions 字段片段。

  行为 (按 CRD schema 字段顺序):
    - afiSafiIn (string array, 可选): AFI/SAFI 列表。
    - asPathLength (ASPathLength, 可选): 委托 loxilb.definitions.asPathLength。
    - matchAsPathSet (MatchAsPathSet, 可选): 委托 loxilb.definitions.matchAsPathSet。
    - matchCommunitySet (MatchCommunitySet, 可选): 委托 loxilb.definitions.matchCommunitySet。
    - matchExtCommunitySet (MatchExtCommunitySet, 可选): 委托 loxilb.definitions.matchExtCommunitySet。
    - matchLargeCommunitySet (MatchLargeCommunitySet, 可选): 委托 loxilb.definitions.matchLargeCommunitySet。
    - nextHopInList (string array, 可选): 下一跳列表。
    - rpki (string, 可选): RPKI 状态，非空时输出。
    - routeType (string, 可选): 路由类型，非空时输出。

  边界: 只输出当前层字段片段；未知字段忽略；无有效字段时输出空字符串；非数组、元素类型非法或下游解析失败时中断渲染。

  入参: BGPConditions map。

  返回值: BGPConditions 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "loxilb.definitions.bgpConditions" (dict "afiSafiIn" (list "ipv4-unicast") "rpki" "valid") }}
*/ -}}
{{- define "loxilb.definitions.bgpConditions" -}}
  {{- /* afiSafiIn（string array, 可选）: AFI/SAFI 列表。 */ -}}
  {{- $_afiSafiInParsed := include "base.get" (list . "afiSafiIn") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_afiSafiInParsed) "true" }}
    {{- fail "[loxilb.definitions.bgpConditions] afiSafiIn: must be array type" }}
  {{- end }}
  {{- $afiSafiIn := list }}
  {{- range $index, $_item := $_afiSafiInParsed }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail (printf "[loxilb.definitions.bgpConditions] afiSafiIn[%d]: must be string type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
    {{- $_itemTrimmed := trim $_item }}
    {{- if $_itemTrimmed }}
      {{- $afiSafiIn = mustAppend $afiSafiIn $_itemTrimmed }}
    {{- end }}
  {{- end }}
  {{- if $afiSafiIn }}
    {{- include "base.field" (list "afiSafiIn" $afiSafiIn "base.slice") }}
  {{- end }}

  {{- /* asPathLength（ASPathLength, 可选）: AS Path 长度条件。 */ -}}
  {{- $_asPathLengthParsed := include "base.get" (list . "asPathLength") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_asPathLengthParsed) "true" }}
    {{- fail "[loxilb.definitions.bgpConditions] asPathLength: must be object type" }}
  {{- end }}
  {{- if $_asPathLengthParsed }}
    {{- $_asPathLength := include "loxilb.definitions.asPathLength" $_asPathLengthParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_asPathLength) "true" }}
      {{- fail "[loxilb.definitions.bgpConditions] asPathLength: loxilb.definitions.asPathLength returned invalid YAML" }}
    {{- end }}
    {{- if $_asPathLength }}
      {{- include "base.field" (list "asPathLength" $_asPathLength "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* matchAsPathSet（MatchAsPathSet, 可选）: AS Path 集合匹配。 */ -}}
  {{- $_matchAsPathSetParsed := include "base.get" (list . "matchAsPathSet") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_matchAsPathSetParsed) "true" }}
    {{- fail "[loxilb.definitions.bgpConditions] matchAsPathSet: must be object type" }}
  {{- end }}
  {{- if $_matchAsPathSetParsed }}
    {{- $_matchAsPathSet := include "loxilb.definitions.matchAsPathSet" $_matchAsPathSetParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_matchAsPathSet) "true" }}
      {{- fail "[loxilb.definitions.bgpConditions] matchAsPathSet: loxilb.definitions.matchAsPathSet returned invalid YAML" }}
    {{- end }}
    {{- if $_matchAsPathSet }}
      {{- include "base.field" (list "matchAsPathSet" $_matchAsPathSet "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* matchCommunitySet（MatchCommunitySet, 可选）: Community 集合匹配。 */ -}}
  {{- $_matchCommunitySetParsed := include "base.get" (list . "matchCommunitySet") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_matchCommunitySetParsed) "true" }}
    {{- fail "[loxilb.definitions.bgpConditions] matchCommunitySet: must be object type" }}
  {{- end }}
  {{- if $_matchCommunitySetParsed }}
    {{- $_matchCommunitySet := include "loxilb.definitions.matchCommunitySet" $_matchCommunitySetParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_matchCommunitySet) "true" }}
      {{- fail "[loxilb.definitions.bgpConditions] matchCommunitySet: loxilb.definitions.matchCommunitySet returned invalid YAML" }}
    {{- end }}
    {{- if $_matchCommunitySet }}
      {{- include "base.field" (list "matchCommunitySet" $_matchCommunitySet "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* matchExtCommunitySet（MatchExtCommunitySet, 可选）: ExtCommunity 集合匹配。 */ -}}
  {{- $_matchExtCommunitySetParsed := include "base.get" (list . "matchExtCommunitySet") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_matchExtCommunitySetParsed) "true" }}
    {{- fail "[loxilb.definitions.bgpConditions] matchExtCommunitySet: must be object type" }}
  {{- end }}
  {{- if $_matchExtCommunitySetParsed }}
    {{- $_matchExtCommunitySet := include "loxilb.definitions.matchExtCommunitySet" $_matchExtCommunitySetParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_matchExtCommunitySet) "true" }}
      {{- fail "[loxilb.definitions.bgpConditions] matchExtCommunitySet: loxilb.definitions.matchExtCommunitySet returned invalid YAML" }}
    {{- end }}
    {{- if $_matchExtCommunitySet }}
      {{- include "base.field" (list "matchExtCommunitySet" $_matchExtCommunitySet "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* matchLargeCommunitySet（MatchLargeCommunitySet, 可选）: LargeCommunity 集合匹配。 */ -}}
  {{- $_matchLargeCommunitySetParsed := include "base.get" (list . "matchLargeCommunitySet") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_matchLargeCommunitySetParsed) "true" }}
    {{- fail "[loxilb.definitions.bgpConditions] matchLargeCommunitySet: must be object type" }}
  {{- end }}
  {{- if $_matchLargeCommunitySetParsed }}
    {{- $_matchLargeCommunitySet := include "loxilb.definitions.matchLargeCommunitySet" $_matchLargeCommunitySetParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_matchLargeCommunitySet) "true" }}
      {{- fail "[loxilb.definitions.bgpConditions] matchLargeCommunitySet: loxilb.definitions.matchLargeCommunitySet returned invalid YAML" }}
    {{- end }}
    {{- if $_matchLargeCommunitySet }}
      {{- include "base.field" (list "matchLargeCommunitySet" $_matchLargeCommunitySet "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* nextHopInList（string array, 可选）: 下一跳列表。 */ -}}
  {{- $_nextHopInListParsed := include "base.get" (list . "nextHopInList") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_nextHopInListParsed) "true" }}
    {{- fail "[loxilb.definitions.bgpConditions] nextHopInList: must be array type" }}
  {{- end }}
  {{- $nextHopInList := list }}
  {{- range $index, $_item := $_nextHopInListParsed }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail (printf "[loxilb.definitions.bgpConditions] nextHopInList[%d]: must be string type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
    {{- $_itemTrimmed := trim $_item }}
    {{- if $_itemTrimmed }}
      {{- $nextHopInList = mustAppend $nextHopInList $_itemTrimmed }}
    {{- end }}
  {{- end }}
  {{- if $nextHopInList }}
    {{- include "base.field" (list "nextHopInList" $nextHopInList "base.slice") }}
  {{- end }}

  {{- /* rpki（string, 可选）: RPKI 状态。 */ -}}
  {{- $rpki := include "base.string.normalize" (include "base.get" (list . "rpki")) | trim }}
  {{- if $rpki }}
    {{- include "base.field" (list "rpki" $rpki "quote") }}
  {{- end }}

  {{- /* routeType（string, 可选）: 路由类型。 */ -}}
  {{- $routeType := include "base.string.normalize" (include "base.get" (list . "routeType")) | trim }}
  {{- if $routeType }}
    {{- include "base.field" (list "routeType" $routeType "quote") }}
  {{- end }}
{{- end }}
