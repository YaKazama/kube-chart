{{- /*
  渲染 Kustomize Replacement target 字段片段。

  行为 (按字段顺序):
    - select (Selector, 必填): 选择目标对象，委托 selector。
    - reject (Selector array, 可选): 排除目标对象列表，逐项委托 selector。
    - fieldPaths (string array, 可选): 目标字段路径列表。
    - options (FieldOptions, 可选): 字段选项，委托 fieldOptions。

  边界: 只输出 target 字段片段，不输出外层键；select 必填非空；不校验目标字段路径。
  入参: Replacement target 字段 map。
  返回值: 可由 fromYaml 解析的 YAML 字段片段；非法配置中断渲染。
  示例: {{- include "kustomize.definitions.replacementTarget" (dict "select" (dict "kind" "Deployment")) }}
*/ -}}
{{- define "kustomize.definitions.replacementTarget" -}}
  {{- /* select（Selector, 必填）: 选择目标对象。 */ -}}
  {{- $_selectProbe := include "base.get" (list . "select") -}}
  {{- if eq (trim $_selectProbe) "" -}}
    {{- fail "[kustomize.definitions.replacementTarget] select: required field is missing or empty" -}}
  {{- end -}}
  {{- $_selectProbeParsed := $_selectProbe | fromYaml -}}
  {{- if eq (include "base.isFromYamlError" $_selectProbeParsed) "true" -}}
    {{- fail "[kustomize.definitions.replacementTarget] select: must be object type" -}}
  {{- end -}}
  {{- if not $_selectProbeParsed -}}
    {{- fail "[kustomize.definitions.replacementTarget] select: required field is missing or empty" -}}
  {{- end -}}
  {{- $_selectRaw := include "base.get" (list . "select" (dict "required" true)) -}}
  {{- $_selectParsed := $_selectRaw | fromYaml -}}
  {{- if eq (include "base.isFromYamlError" $_selectParsed) "true" -}}
    {{- fail "[kustomize.definitions.replacementTarget] select: must be object type" -}}
  {{- end -}}
  {{- if not $_selectParsed -}}
    {{- fail "[kustomize.definitions.replacementTarget] select: required field is missing or empty" -}}
  {{- end -}}
  {{- $_select := include "kustomize.definitions.selector" $_selectParsed | fromYaml -}}
  {{- if eq (include "base.isFromYamlError" $_select) "true" -}}
    {{- fail "[kustomize.definitions.replacementTarget] select: kustomize.definitions.selector returned invalid YAML" -}}
  {{- end -}}
  {{- if not $_select -}}
    {{- fail "[kustomize.definitions.replacementTarget] select: kustomize.definitions.selector returned empty output" -}}
  {{- end -}}
  {{- include "base.field" (list "select" $_select "base.map") -}}

  {{- /* reject（Selector array, 可选）: 排除目标对象列表。 */ -}}
  {{- $_rejectParsed := include "base.get" (list . "reject") | fromYamlArray -}}
  {{- if eq (include "base.isFromYamlArrayError" $_rejectParsed) "true" -}}
    {{- fail "[kustomize.definitions.replacementTarget] reject: must be array type" -}}
  {{- end -}}
  {{- $reject := list -}}
  {{- range $index, $_item := $_rejectParsed -}}
    {{- if not (kindIs "map" $_item) -}}
      {{- fail (printf "[kustomize.definitions.replacementTarget] reject[%d]: must be object type, got '%s'" $index (kindOf $_item)) -}}
    {{- end -}}
    {{- if not $_item -}}
      {{- fail (printf "[kustomize.definitions.replacementTarget] reject[%d]: must not be empty" $index) -}}
    {{- end -}}
    {{- $_rendered := include "kustomize.definitions.selector" $_item | fromYaml -}}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" -}}
      {{- fail (printf "[kustomize.definitions.replacementTarget] reject[%d]: kustomize.definitions.selector returned invalid YAML" $index) -}}
    {{- end -}}
    {{- if not $_rendered -}}
      {{- fail (printf "[kustomize.definitions.replacementTarget] reject[%d]: kustomize.definitions.selector returned empty output" $index) -}}
    {{- end -}}
    {{- $reject = mustAppend $reject $_rendered -}}
  {{- end -}}
  {{- if $reject -}}
    {{- include "base.field" (list "reject" $reject "base.slice") -}}
  {{- end -}}

  {{- /* fieldPaths（string array, 可选）: 目标字段路径列表。 */ -}}
  {{- $_fieldPathsParsed := include "base.get" (list . "fieldPaths") | fromYamlArray -}}
  {{- if eq (include "base.isFromYamlArrayError" $_fieldPathsParsed) "true" -}}
    {{- fail "[kustomize.definitions.replacementTarget] fieldPaths: must be array type" -}}
  {{- end -}}
  {{- $fieldPaths := list -}}
  {{- range $index, $_item := $_fieldPathsParsed -}}
    {{- if not (kindIs "string" $_item) -}}
      {{- fail (printf "[kustomize.definitions.replacementTarget] fieldPaths[%d]: must be string type, got '%s'" $index (kindOf $_item)) -}}
    {{- end -}}
    {{- $item := trim $_item -}}
    {{- if eq $item "" -}}
      {{- fail (printf "[kustomize.definitions.replacementTarget] fieldPaths[%d]: must not be empty" $index) -}}
    {{- end -}}
    {{- $fieldPaths = mustAppend $fieldPaths $item -}}
  {{- end -}}
  {{- if $fieldPaths -}}
    {{- include "base.field" (list "fieldPaths" $fieldPaths "base.slice") -}}
  {{- end -}}

  {{- /* options（FieldOptions, 可选）: 字段选项。 */ -}}
  {{- $_optionsRaw := include "base.get" (list . "options") -}}
  {{- if ne (trim $_optionsRaw) "" -}}
    {{- $_optionsParsed := $_optionsRaw | fromYaml -}}
    {{- if eq (include "base.isFromYamlError" $_optionsParsed) "true" -}}
      {{- fail "[kustomize.definitions.replacementTarget] options: must be object type" -}}
    {{- end -}}
    {{- if $_optionsParsed -}}
      {{- $_options := include "kustomize.definitions.fieldOptions" $_optionsParsed | fromYaml -}}
      {{- if eq (include "base.isFromYamlError" $_options) "true" -}}
        {{- fail "[kustomize.definitions.replacementTarget] options: kustomize.definitions.fieldOptions returned invalid YAML" -}}
      {{- end -}}
      {{- if $_options -}}
        {{- include "base.field" (list "options" $_options "base.map") -}}
      {{- end -}}
    {{- end -}}
  {{- end -}}
{{- end }}
