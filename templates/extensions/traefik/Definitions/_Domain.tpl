{{- /*
  渲染 Domain 字段片段。

  行为 (按 CRD schema 字段顺序):
    - main (string, 可选): 主域名。
    - sans (string array, 可选): 主体备用域名列表。

  边界:
    - 只输出 Domain 的字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.definitions.domain] 前缀；委托 base.* 时保留其自身前缀。

  入参: Domain map。

  返回值: Domain 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.definitions.domain" (dict "main" "example") }}
*/ -}}
{{- define "traefik.definitions.domain" -}}
  {{- /* main（string, 可选）: 主域名。 */ -}}
  {{- $main := include "base.string.normalize" (include "base.get" (list . "main")) | trim }}
  {{- if $main }}
    {{- include "base.field" (list "main" $main) }}
  {{- end }}

  {{- /* sans（string array, 可选）: 主体备用域名列表。 */ -}}
  {{- $_sansParsed := include "base.get" (list . "sans") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_sansParsed) "true" }}
    {{- fail "[traefik.definitions.domain] sans: must be array type" }}
  {{- end }}
  {{- $sans := list }}
  {{- range $index, $_item := $_sansParsed }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail (printf "[traefik.definitions.domain] sans[%d]: must be string type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
    {{- $sans = mustAppend $sans (trim $_item) }}
  {{- end }}
  {{- if $sans }}
    {{- include "base.field" (list "sans" $sans "base.slice") }}
  {{- end }}
{{- end }}
