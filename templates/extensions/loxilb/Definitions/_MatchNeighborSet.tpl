{{- /*
  渲染 MatchNeighborSet 字段片段。

  行为 (按 CRD schema 字段顺序):
    - matchSetOption (string, 可选): 集合匹配选项，非空时输出。
    - neighborSet (string, 可选): 邻居集合名，非空时输出。

  边界: 只输出当前层字段片段；未知字段忽略；无有效字段时输出空字符串；非法类型中断渲染。

  入参: MatchNeighborSet map。

  返回值: MatchNeighborSet 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "loxilb.definitions.matchNeighborSet" (dict "matchSetOption" "any" "neighborSet" "ns2") }}
*/ -}}
{{- define "loxilb.definitions.matchNeighborSet" -}}
  {{- /* matchSetOption（string, 可选）: 集合匹配选项。 */ -}}
  {{- $matchSetOption := include "base.string.normalize" (include "base.get" (list . "matchSetOption")) | trim }}
  {{- if $matchSetOption }}
    {{- include "base.field" (list "matchSetOption" $matchSetOption "quote") }}
  {{- end }}

  {{- /* neighborSet（string, 可选）: 邻居集合名。 */ -}}
  {{- $neighborSet := include "base.string.normalize" (include "base.get" (list . "neighborSet")) | trim }}
  {{- if $neighborSet }}
    {{- include "base.field" (list "neighborSet" $neighborSet "quote") }}
  {{- end }}
{{- end }}
