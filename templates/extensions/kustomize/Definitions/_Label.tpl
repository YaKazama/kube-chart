{{- /*
  渲染 Kustomize Label 字段片段。

  行为 (按字段顺序):
    - pairs (object, 可选): 标签键值映射，委托 stringMap。
    - includeSelectors (boolean, 可选): 是否同时注入选择器，显式 false 输出。
    - includeTemplates (boolean, 可选): 是否同时注入 Pod 模板标签，显式 false 输出。
    - includeVolumeClaimTemplates (boolean, 可选): 是否同时注入 volumeClaimTemplates 标签，显式 false 输出。
    - fields (FieldSpec array, 可选): 自定义字段列表，逐项委托 fieldSpec。

  边界: 只输出 Label 字段片段，不输出外层键；不得为空对象；不验证选择器冲突。
  入参: Label 字段 map。
  返回值: 可由 fromYaml 解析的 YAML 字段片段；非法配置中断渲染。
  示例: {{- include "kustomize.definitions.label" (dict "pairs" (dict "app" "demo") "includeSelectors" true) }}
*/ -}}
{{- define "kustomize.definitions.label" -}}
  {{- $hasField := false -}}

  {{- /* pairs（object, 可选）: 标签键值映射。 */ -}}
  {{- $_pairsRaw := include "base.get" (list . "pairs") -}}
  {{- if ne (trim $_pairsRaw) "" -}}
    {{- $_pairsParsed := $_pairsRaw | fromYaml -}}
    {{- if eq (include "base.isFromYamlError" $_pairsParsed) "true" -}}
      {{- fail "[kustomize.definitions.label] pairs: must be object type" -}}
    {{- end -}}
    {{- if $_pairsParsed -}}
      {{- $_pairs := include "kustomize.definitions.stringMap" $_pairsParsed | fromYaml -}}
      {{- if eq (include "base.isFromYamlError" $_pairs) "true" -}}
        {{- fail "[kustomize.definitions.label] pairs: kustomize.definitions.stringMap returned invalid YAML" -}}
      {{- end -}}
      {{- if $_pairs -}}
        {{- include "base.field" (list "pairs" $_pairs "base.map") -}}
        {{- $hasField = true -}}
      {{- end -}}
    {{- end -}}
  {{- end -}}

  {{- /* includeSelectors（boolean, 可选）: 是否同时注入选择器。 */ -}}
  {{- $includeSelectors := include "base.scalar.bool" (include "base.get" (list . "includeSelectors") | trim) -}}
  {{- if $includeSelectors -}}
    {{- include "base.field" (list "includeSelectors" $includeSelectors "base.bool") -}}
    {{- $hasField = true -}}
  {{- end -}}

  {{- /* includeTemplates（boolean, 可选）: 是否同时注入 Pod 模板标签。 */ -}}
  {{- $includeTemplates := include "base.scalar.bool" (include "base.get" (list . "includeTemplates") | trim) -}}
  {{- if $includeTemplates -}}
    {{- include "base.field" (list "includeTemplates" $includeTemplates "base.bool") -}}
    {{- $hasField = true -}}
  {{- end -}}

  {{- /* includeVolumeClaimTemplates（boolean, 可选）: 是否同时注入 volumeClaimTemplates 标签。 */ -}}
  {{- $includeVolumeClaimTemplates := include "base.scalar.bool" (include "base.get" (list . "includeVolumeClaimTemplates") | trim) -}}
  {{- if $includeVolumeClaimTemplates -}}
    {{- include "base.field" (list "includeVolumeClaimTemplates" $includeVolumeClaimTemplates "base.bool") -}}
    {{- $hasField = true -}}
  {{- end -}}

  {{- /* fields（FieldSpec array, 可选）: 自定义字段列表。 */ -}}
  {{- $_fieldsParsed := include "base.get" (list . "fields") | fromYamlArray -}}
  {{- if eq (include "base.isFromYamlArrayError" $_fieldsParsed) "true" -}}
    {{- fail "[kustomize.definitions.label] fields: must be array type" -}}
  {{- end -}}
  {{- $fields := list -}}
  {{- range $index, $_item := $_fieldsParsed -}}
    {{- if not (kindIs "map" $_item) -}}
      {{- fail (printf "[kustomize.definitions.label] fields[%d]: must be object type, got '%s'" $index (kindOf $_item)) -}}
    {{- end -}}
    {{- if not $_item -}}
      {{- fail (printf "[kustomize.definitions.label] fields[%d]: must not be empty" $index) -}}
    {{- end -}}
    {{- $_rendered := include "kustomize.definitions.fieldSpec" $_item | fromYaml -}}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" -}}
      {{- fail (printf "[kustomize.definitions.label] fields[%d]: kustomize.definitions.fieldSpec returned invalid YAML" $index) -}}
    {{- end -}}
    {{- if not $_rendered -}}
      {{- fail (printf "[kustomize.definitions.label] fields[%d]: kustomize.definitions.fieldSpec returned empty output" $index) -}}
    {{- end -}}
    {{- $fields = mustAppend $fields $_rendered -}}
  {{- end -}}
  {{- if $fields -}}
    {{- include "base.field" (list "fields" $fields "base.slice") -}}
    {{- $hasField = true -}}
  {{- end -}}

  {{- if not $hasField -}}
    {{- fail "[kustomize.definitions.label] label: must not be empty" -}}
  {{- end -}}
{{- end }}
