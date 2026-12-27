{{- /*
  渲染 Kustomize SortOptions 字段片段。

  行为 (按字段顺序):
    - order (string, 可选): 排序策略，枚举 legacy / fifo，大小写不敏感归一化。
    - legacySortOptions (LegacySortOptions, 可选): legacy 排序附加列表，委托 legacySortOptions。

  边界: 只输出 SortOptions 字段片段，不输出外层键；order 为 fifo 时不丢弃 legacySortOptions。
  入参: SortOptions 字段 map。
  返回值: 可由 fromYaml 解析的 YAML 字段片段；全部缺失时返回空输出。
  示例: {{- include "kustomize.definitions.sortOptions" (dict "order" "fifo") }}
*/ -}}
{{- define "kustomize.definitions.sortOptions" -}}
  {{- /* order（string, 可选）: 排序策略。 */ -}}
  {{- $_orderRaw := include "base.get" (list . "order") -}}
  {{- $order := include "base.string.normalize" $_orderRaw | trim -}}
  {{- if $order -}}
    {{- $orderAllows := list "legacy" "fifo" -}}
    {{- $order = include "base.string.enum" (list $order $orderAllows) -}}
    {{- include "base.field" (list "order" $order "base.string" $orderAllows) -}}
  {{- end -}}

  {{- /* legacySortOptions（LegacySortOptions, 可选）: legacy 排序附加列表。 */ -}}
  {{- $_legacyRaw := include "base.get" (list . "legacySortOptions") -}}
  {{- if ne (trim $_legacyRaw) "" -}}
    {{- $_legacyParsed := $_legacyRaw | fromYaml -}}
    {{- if eq (include "base.isFromYamlError" $_legacyParsed) "true" -}}
      {{- fail "[kustomize.definitions.sortOptions] legacySortOptions: must be object type" -}}
    {{- end -}}
    {{- if $_legacyParsed -}}
      {{- $_legacy := include "kustomize.definitions.legacySortOptions" $_legacyParsed | fromYaml -}}
      {{- if eq (include "base.isFromYamlError" $_legacy) "true" -}}
        {{- fail "[kustomize.definitions.sortOptions] legacySortOptions: kustomize.definitions.legacySortOptions returned invalid YAML" -}}
      {{- end -}}
      {{- if $_legacy -}}
        {{- include "base.field" (list "legacySortOptions" $_legacy "base.map") -}}
      {{- end -}}
    {{- end -}}
  {{- end -}}
{{- end }}
