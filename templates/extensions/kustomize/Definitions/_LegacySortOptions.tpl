{{- /*
  渲染 Kustomize LegacySortOptions 字段片段。

  行为 (按字段顺序):
    - orderFirst (string array, 可选): 优先排在前的资源类型列表。
    - orderLast (string array, 可选): 排在最后的资源类型列表。

  边界: 只输出 LegacySortOptions 字段片段，不输出外层键；不校验 Kind 存在性。
  入参: LegacySortOptions 字段 map。
  返回值: 可由 fromYaml 解析的 YAML 字段片段；全部缺失时返回空输出。
  示例: {{- include "kustomize.definitions.legacySortOptions" (dict "orderFirst" (list "Namespace")) }}
*/ -}}
{{- define "kustomize.definitions.legacySortOptions" -}}
  {{- /* orderFirst（string array, 可选）: 优先排在前的资源类型列表。 */ -}}
  {{- $_orderFirstParsed := include "base.get" (list . "orderFirst") | fromYamlArray -}}
  {{- if eq (include "base.isFromYamlArrayError" $_orderFirstParsed) "true" -}}
    {{- fail "[kustomize.definitions.legacySortOptions] orderFirst: must be array type" -}}
  {{- end -}}
  {{- $orderFirst := list -}}
  {{- range $index, $_item := $_orderFirstParsed -}}
    {{- if not (kindIs "string" $_item) -}}
      {{- fail (printf "[kustomize.definitions.legacySortOptions] orderFirst[%d]: must be string type, got '%s'" $index (kindOf $_item)) -}}
    {{- end -}}
    {{- $item := trim $_item -}}
    {{- if eq $item "" -}}
      {{- fail (printf "[kustomize.definitions.legacySortOptions] orderFirst[%d]: must not be empty" $index) -}}
    {{- end -}}
    {{- $orderFirst = mustAppend $orderFirst $item -}}
  {{- end -}}
  {{- if $orderFirst -}}
    {{- include "base.field" (list "orderFirst" $orderFirst "base.slice") -}}
  {{- end -}}

  {{- /* orderLast（string array, 可选）: 排在最后的资源类型列表。 */ -}}
  {{- $_orderLastParsed := include "base.get" (list . "orderLast") | fromYamlArray -}}
  {{- if eq (include "base.isFromYamlArrayError" $_orderLastParsed) "true" -}}
    {{- fail "[kustomize.definitions.legacySortOptions] orderLast: must be array type" -}}
  {{- end -}}
  {{- $orderLast := list -}}
  {{- range $index, $_item := $_orderLastParsed -}}
    {{- if not (kindIs "string" $_item) -}}
      {{- fail (printf "[kustomize.definitions.legacySortOptions] orderLast[%d]: must be string type, got '%s'" $index (kindOf $_item)) -}}
    {{- end -}}
    {{- $item := trim $_item -}}
    {{- if eq $item "" -}}
      {{- fail (printf "[kustomize.definitions.legacySortOptions] orderLast[%d]: must not be empty" $index) -}}
    {{- end -}}
    {{- $orderLast = mustAppend $orderLast $item -}}
  {{- end -}}
  {{- if $orderLast -}}
    {{- include "base.field" (list "orderLast" $orderLast "base.slice") -}}
  {{- end -}}
{{- end }}
