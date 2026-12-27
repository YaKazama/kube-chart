{{- /*
  渲染 Spiffe 字段片段。

  行为 (按 CRD schema 字段顺序):
    - ids (string array, 可选): 允许的 SPIFFE ID 列表（优先于 spiffe.trustDomain）。
    - trustDomain (string, 可选): 允许的 SPIFFE 信任域。

  边界:
    - 只输出 Spiffe 的字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.definitions.spiffe] 前缀；委托 base.* 时保留其自身前缀。

  入参: Spiffe map。

  返回值: Spiffe 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.definitions.spiffe" (dict "ids" (list "example")) }}
*/ -}}
{{- define "traefik.definitions.spiffe" -}}
  {{- /* ids（string array, 可选）: 允许的 SPIFFE ID 列表（优先于 spiffe.trustDomain）。 */ -}}
  {{- $_idsParsed := include "base.get" (list . "ids") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_idsParsed) "true" }}
    {{- fail "[traefik.definitions.spiffe] ids: must be array type" }}
  {{- end }}
  {{- $ids := list }}
  {{- range $index, $_item := $_idsParsed }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail (printf "[traefik.definitions.spiffe] ids[%d]: must be string type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
    {{- $ids = mustAppend $ids (trim $_item) }}
  {{- end }}
  {{- if $ids }}
    {{- include "base.field" (list "ids" $ids "base.slice") }}
  {{- end }}

  {{- /* trustDomain（string, 可选）: 允许的 SPIFFE 信任域。 */ -}}
  {{- $trustDomain := include "base.string.normalize" (include "base.get" (list . "trustDomain")) | trim }}
  {{- if $trustDomain }}
    {{- include "base.field" (list "trustDomain" $trustDomain) }}
  {{- end }}
{{- end }}
