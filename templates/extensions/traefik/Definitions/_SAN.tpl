{{- /*
  渲染 SAN 字段片段。

  行为 (按 CRD schema 字段顺序):
    - type (string, 可选): 类型标识。
    - value (string, 可选): 字段含义见上级字段。

  边界:
    - 只输出 SAN 的字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.definitions.san] 前缀；委托 base.* 时保留其自身前缀。

  入参: SAN map。

  返回值: SAN 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.definitions.san" (dict "type" "example") }}
*/ -}}
{{- define "traefik.definitions.san" -}}
  {{- /* type（string, 可选）: 类型标识。 */ -}}
  {{- $type := include "base.string.normalize" (include "base.get" (list . "type")) | trim }}
  {{- if $type }}
    {{- include "base.field" (list "type" $type) }}
  {{- end }}

  {{- /* value（string, 可选）: 字段含义见上级字段。 */ -}}
  {{- $value := include "base.string.normalize" (include "base.get" (list . "value")) | trim }}
  {{- if $value }}
    {{- include "base.field" (list "value" $value) }}
  {{- end }}
{{- end }}
