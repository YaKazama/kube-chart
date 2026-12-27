{{- /*
  渲染 StripPrefixRegex 字段片段。

  行为 (按 CRD schema 字段顺序):
    - regex (string array, 可选): 用于匹配请求 URL 中路径前缀的正则。

  边界:
    - 只输出 StripPrefixRegex 的字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.definitions.stripPrefixRegex] 前缀；委托 base.* 时保留其自身前缀。

  入参: StripPrefixRegex map。

  返回值: StripPrefixRegex 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.definitions.stripPrefixRegex" (dict "regex" (list "example")) }}
*/ -}}
{{- define "traefik.definitions.stripPrefixRegex" -}}
  {{- /* regex（string array, 可选）: 用于匹配请求 URL 中路径前缀的正则。 */ -}}
  {{- $_regexParsed := include "base.get" (list . "regex") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_regexParsed) "true" }}
    {{- fail "[traefik.definitions.stripPrefixRegex] regex: must be array type" }}
  {{- end }}
  {{- $regex := list }}
  {{- range $index, $_item := $_regexParsed }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail (printf "[traefik.definitions.stripPrefixRegex] regex[%d]: must be string type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
    {{- $regex = mustAppend $regex (trim $_item) }}
  {{- end }}
  {{- if $regex }}
    {{- include "base.field" (list "regex" $regex "base.slice") }}
  {{- end }}
{{- end }}
