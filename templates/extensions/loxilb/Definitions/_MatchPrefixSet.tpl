{{- /*
  渲染 MatchPrefixSet 字段片段。

  行为 (按 CRD schema 字段顺序):
    - matchSetOption (string, 可选): 集合匹配选项，非空时输出。
    - prefixSet (string, 可选): 前缀集合名，非空时输出。

  边界: 只输出当前层字段片段；未知字段忽略；无有效字段时输出空字符串；非法类型中断渲染。

  入参: MatchPrefixSet map。

  返回值: MatchPrefixSet 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "loxilb.definitions.matchPrefixSet" (dict "matchSetOption" "any" "prefixSet" "ps1") }}
*/ -}}
{{- define "loxilb.definitions.matchPrefixSet" -}}
  {{- /* matchSetOption（string, 可选）: 集合匹配选项。 */ -}}
  {{- $matchSetOption := include "base.string.normalize" (include "base.get" (list . "matchSetOption")) | trim }}
  {{- if $matchSetOption }}
    {{- include "base.field" (list "matchSetOption" $matchSetOption "quote") }}
  {{- end }}

  {{- /* prefixSet（string, 可选）: 前缀集合名。 */ -}}
  {{- $prefixSet := include "base.string.normalize" (include "base.get" (list . "prefixSet")) | trim }}
  {{- if $prefixSet }}
    {{- include "base.field" (list "prefixSet" $prefixSet "quote") }}
  {{- end }}
{{- end }}
