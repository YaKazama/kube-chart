{{- /*
  渲染 StripPrefix 字段片段。

  行为 (按 CRD schema 字段顺序):
    - forceSlash (boolean, 可选): ForceSlash 选项已弃用，请移除该选项。其作用是在必要时代之以 `/` 以确保剥离后的路径不为空。
    - prefixes (string array, 可选): 要从请求 URL 中剥离的前缀列表。

  边界:
    - 只输出 StripPrefix 的字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.definitions.stripPrefix] 前缀；委托 base.* 时保留其自身前缀。

  入参: StripPrefix map。

  返回值: StripPrefix 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.definitions.stripPrefix" (dict "forceSlash" true) }}
*/ -}}
{{- define "traefik.definitions.stripPrefix" -}}
  {{- /* forceSlash（boolean, 可选）: ForceSlash 选项已弃用，请移除该选项。其作用是在必要时代之以 `/` 以确保剥离后的路径不为空。 */ -}}
  {{- $forceSlash := include "base.scalar.bool" (include "base.get" (list . "forceSlash") | trim) }}
  {{- if $forceSlash }}
    {{- include "base.field" (list "forceSlash" $forceSlash "base.bool") }}
  {{- end }}

  {{- /* prefixes（string array, 可选）: 要从请求 URL 中剥离的前缀列表。 */ -}}
  {{- $_prefixesParsed := include "base.get" (list . "prefixes") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_prefixesParsed) "true" }}
    {{- fail "[traefik.definitions.stripPrefix] prefixes: must be array type" }}
  {{- end }}
  {{- $prefixes := list }}
  {{- range $index, $_item := $_prefixesParsed }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail (printf "[traefik.definitions.stripPrefix] prefixes[%d]: must be string type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
    {{- $prefixes = mustAppend $prefixes (trim $_item) }}
  {{- end }}
  {{- if $prefixes }}
    {{- include "base.field" (list "prefixes" $prefixes "base.slice") }}
  {{- end }}
{{- end }}
