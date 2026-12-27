{{- /*
  渲染 IPWhiteList 字段片段。

  行为 (按 CRD schema 字段顺序):
    - sourceRange (string array, 可选): 允许的 IP 或 IP 范围（支持 CIDR 表示法）。

  边界:
    - 只输出 IPWhiteList 的字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.definitions.middlewareTCPIPWhiteList] 前缀；委托 base.* 时保留其自身前缀。

  入参: IPWhiteList map。

  返回值: IPWhiteList 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.definitions.middlewareTCPIPWhiteList" (dict "sourceRange" (list "example")) }}
*/ -}}
{{- define "traefik.definitions.middlewareTCPIPWhiteList" -}}
  {{- /* sourceRange（string array, 可选）: 允许的 IP 或 IP 范围（支持 CIDR 表示法）。 */ -}}
  {{- $_sourceRangeParsed := include "base.get" (list . "sourceRange") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_sourceRangeParsed) "true" }}
    {{- fail "[traefik.definitions.middlewareTCPIPWhiteList] sourceRange: must be array type" }}
  {{- end }}
  {{- $sourceRange := list }}
  {{- range $index, $_item := $_sourceRangeParsed }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail (printf "[traefik.definitions.middlewareTCPIPWhiteList] sourceRange[%d]: must be string type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
    {{- $sourceRange = mustAppend $sourceRange (trim $_item) }}
  {{- end }}
  {{- if $sourceRange }}
    {{- include "base.field" (list "sourceRange" $sourceRange "base.slice") }}
  {{- end }}
{{- end }}
