{{- /*
  渲染社区设置字段片段，由 setCommunity、setExtCommunity 与 setLargeCommunity 共用。

  行为 (按 CRD schema 字段顺序):
    - options (string, 可选): 社区操作选项，非空时输出。
    - setCommunityMethod (string array, 可选): 社区值列表，逐项校验为 string，清洗后为空时省略。

  边界: 只输出当前层字段片段；未知字段忽略；无有效字段时输出空字符串；非数组或元素类型非法时中断渲染。

  入参: 含 options 与 setCommunityMethod 的 map。

  返回值: 社区设置字段的 YAML 片段；无有效字段时为空字符串。

  示例:
    {{- include "loxilb.definitions.communitySet" (dict "options" "additive" "setCommunityMethod" (list "1234:1234")) }}
*/ -}}
{{- define "loxilb.definitions.communitySet" -}}
  {{- /* options（string, 可选）: 社区操作选项。 */ -}}
  {{- $options := include "base.string.normalize" (include "base.get" (list . "options")) | trim }}
  {{- if $options }}
    {{- include "base.field" (list "options" $options "quote") }}
  {{- end }}

  {{- /* setCommunityMethod（string array, 可选）: 社区值列表。 */ -}}
  {{- $_setCommunityMethodParsed := include "base.get" (list . "setCommunityMethod") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_setCommunityMethodParsed) "true" }}
    {{- fail "[loxilb.definitions.communitySet] setCommunityMethod: must be array type" }}
  {{- end }}
  {{- $setCommunityMethod := list }}
  {{- range $index, $_item := $_setCommunityMethodParsed }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail (printf "[loxilb.definitions.communitySet] setCommunityMethod[%d]: must be string type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
    {{- $_itemTrimmed := trim $_item }}
    {{- if $_itemTrimmed }}
      {{- $setCommunityMethod = mustAppend $setCommunityMethod $_itemTrimmed }}
    {{- end }}
  {{- end }}
  {{- if $setCommunityMethod }}
    {{- include "base.field" (list "setCommunityMethod" $setCommunityMethod "base.slice") }}
  {{- end }}
{{- end }}
