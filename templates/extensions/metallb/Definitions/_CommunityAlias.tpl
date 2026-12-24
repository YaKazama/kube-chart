{{- /*
  渲染 MetalLB CommunityAlias 字段片段。

  行为 (按 MetalLB API 文档字段顺序):
    - name (string, 可选): 解码并 trim，非空时以带引号标量输出，空值省略。
    - value (string, 可选): 解码并 trim，非空时以带引号标量输出，空值省略。

  边界:
    - 只输出当前层字段，未声明键静默忽略。
    - 不校验 BGP community 值格式，该语义由 MetalLB webhook 承担。

  入参: CommunityAlias 项 map，包含 name 与 value。

  返回值: 可嵌入 communities 元素的 YAML 字段片段；非法入参中断渲染。

  示例:
    {{- include "metallb.definitions.communityAlias" (dict "name" "my-community" "value" "1234:1234") }}
*/ -}}
{{- define "metallb.definitions.communityAlias" -}}
  {{- /* name（string, 可选）: 解码并 trim，非空时带引号输出。 */ -}}
  {{- $name := include "base.string.normalize" (include "base.get" (list . "name")) | trim }}
  {{- if $name }}
    {{- include "base.field" (list "name" $name "quote") }}
  {{- end }}

  {{- /* value（string, 可选）: 解码并 trim，非空时带引号输出。 */ -}}
  {{- $value := include "base.string.normalize" (include "base.get" (list . "value")) | trim }}
  {{- if $value }}
    {{- include "base.field" (list "value" $value "quote") }}
  {{- end }}
{{- end }}
