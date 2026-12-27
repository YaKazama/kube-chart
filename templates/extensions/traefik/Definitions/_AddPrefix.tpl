{{- /*
  渲染 AddPrefix 字段片段。

  行为 (按 CRD schema 字段顺序):
    - prefix (string, 可选): 请求路径前缀，必须以 / 开头。

  边界:
    - 只输出 AddPrefix 的字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - prefix 不以 / 开头时中断渲染；校验只判断首字符，不改写原值。
    - 本模板失败消息使用 [traefik.definitions.addPrefix] 前缀；委托 base.* 时保留其自身前缀。

  入参: AddPrefix map。

  返回值: AddPrefix 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.definitions.addPrefix" (dict "prefix" "/api") }}
*/ -}}
{{- define "traefik.definitions.addPrefix" -}}
  {{- /* prefix（string, 可选）: 请求路径前缀，必须以 / 开头。 */ -}}
  {{- $prefix := include "base.string.normalize" (include "base.get" (list . "prefix")) | trim }}
  {{- if $prefix }}
    {{- if not (hasPrefix "/" $prefix) }}
      {{- fail (printf "[traefik.definitions.addPrefix] prefix: must start with '/', got '%s'" $prefix) }}
    {{- end }}
    {{- include "base.field" (list "prefix" $prefix) }}
  {{- end }}
{{- end }}
