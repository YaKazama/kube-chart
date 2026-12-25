{{- /*
  渲染 MatchCommunitySet 字段片段。

  行为 (按 CRD schema 字段顺序):
    - communitySet (string, 可选): Community 集合名，非空时输出。
    - matchSetOptions (string, 可选): 集合匹配选项，非空时输出。

  边界: 只输出当前层字段片段；未知字段忽略；无有效字段时输出空字符串；非法类型中断渲染。

  入参: MatchCommunitySet map。

  返回值: MatchCommunitySet 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "loxilb.definitions.matchCommunitySet" (dict "communitySet" "cs1" "matchSetOptions" "any") }}
*/ -}}
{{- define "loxilb.definitions.matchCommunitySet" -}}
  {{- /* communitySet（string, 可选）: Community 集合名。 */ -}}
  {{- $communitySet := include "base.string.normalize" (include "base.get" (list . "communitySet")) | trim }}
  {{- if $communitySet }}
    {{- include "base.field" (list "communitySet" $communitySet "quote") }}
  {{- end }}

  {{- /* matchSetOptions（string, 可选）: 集合匹配选项。 */ -}}
  {{- $matchSetOptions := include "base.string.normalize" (include "base.get" (list . "matchSetOptions")) | trim }}
  {{- if $matchSetOptions }}
    {{- include "base.field" (list "matchSetOptions" $matchSetOptions "quote") }}
  {{- end }}
{{- end }}
