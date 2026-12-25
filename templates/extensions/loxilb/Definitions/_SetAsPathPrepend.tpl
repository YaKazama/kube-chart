{{- /*
  渲染 SetAsPathPrepend 字段片段。

  行为 (按 CRD schema 字段顺序):
    - as (string, 可选): AS 号，非空时输出。
    - repeatN (integer, 可选): 重复次数，非空时输出。

  边界: 只输出当前层字段片段；未知字段忽略；无有效字段时输出空字符串；非法类型中断渲染。

  入参: SetAsPathPrepend map。

  返回值: SetAsPathPrepend 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "loxilb.definitions.setAsPathPrepend" (dict "as" "65123" "repeatN" 3) }}
*/ -}}
{{- define "loxilb.definitions.setAsPathPrepend" -}}
  {{- /* as（string, 可选）: AS 号。 */ -}}
  {{- $as := include "base.string.normalize" (include "base.get" (list . "as")) | trim }}
  {{- if $as }}
    {{- include "base.field" (list "as" $as "quote") }}
  {{- end }}

  {{- /* repeatN（integer, 可选）: 重复次数。 */ -}}
  {{- $_repeatNRaw := include "base.get" (list . "repeatN") }}
  {{- if $_repeatNRaw }}
    {{- $repeatN := int (include "base.scalar.int" $_repeatNRaw) }}
    {{- include "base.field" (list "repeatN" $repeatN "base.int") }}
  {{- end }}
{{- end }}
