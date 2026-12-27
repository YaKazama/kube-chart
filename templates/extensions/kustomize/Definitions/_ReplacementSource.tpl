{{- /*
  渲染 Kustomize Replacement source 字段片段。

  行为 (按字段顺序):
    - group (string, 可选): 源对象资源组。
    - version (string, 可选): 源对象资源版本。
    - kind (string, 可选): 源对象资源类型。
    - name (string, 可选): 源对象名称。
    - namespace (string, 可选): 源对象命名空间。
    - fieldPath (string, 可选): 源字段路径。
    - options (FieldOptions, 可选): 字段选项，委托 fieldOptions。

  边界: 入参须为非空对象 map；只输出 source 字段片段，不输出外层键；不校验字段路径与选择器唯一性。
  入参: Replacement source 字段 map。
  返回值: 可由 fromYaml 解析的 YAML 字段片段；非法配置中断渲染。
  示例: {{- include "kustomize.definitions.replacementSource" (dict "kind" "ConfigMap" "fieldPath" "metadata.name") }}
*/ -}}
{{- define "kustomize.definitions.replacementSource" -}}
  {{- /* group（string, 可选）: 源对象资源组。 */ -}}
  {{- $_groupRaw := include "base.get" (list . "group") -}}
  {{- $group := include "base.string.normalize" $_groupRaw | trim -}}
  {{- if $group -}}
    {{- include "base.field" (list "group" $group) -}}
  {{- end -}}

  {{- /* version（string, 可选）: 源对象资源版本。 */ -}}
  {{- $_versionRaw := include "base.get" (list . "version") -}}
  {{- $version := include "base.string.normalize" $_versionRaw | trim -}}
  {{- if $version -}}
    {{- include "base.field" (list "version" $version) -}}
  {{- end -}}

  {{- /* kind（string, 可选）: 源对象资源类型。 */ -}}
  {{- $_kindRaw := include "base.get" (list . "kind") -}}
  {{- $kind := include "base.string.normalize" $_kindRaw | trim -}}
  {{- if $kind -}}
    {{- include "base.field" (list "kind" $kind) -}}
  {{- end -}}

  {{- /* name（string, 可选）: 源对象名称。 */ -}}
  {{- $_nameRaw := include "base.get" (list . "name") -}}
  {{- $name := include "base.string.normalize" $_nameRaw | trim -}}
  {{- if $name -}}
    {{- include "base.field" (list "name" $name) -}}
  {{- end -}}

  {{- /* namespace（string, 可选）: 源对象命名空间。 */ -}}
  {{- $_namespaceRaw := include "base.get" (list . "namespace") -}}
  {{- $namespace := include "base.string.normalize" $_namespaceRaw | trim -}}
  {{- if $namespace -}}
    {{- include "base.field" (list "namespace" $namespace) -}}
  {{- end -}}

  {{- /* fieldPath（string, 可选）: 源字段路径。 */ -}}
  {{- $_fieldPathRaw := include "base.get" (list . "fieldPath") -}}
  {{- $fieldPath := include "base.string.normalize" $_fieldPathRaw | trim -}}
  {{- if $fieldPath -}}
    {{- include "base.field" (list "fieldPath" $fieldPath) -}}
  {{- end -}}

  {{- /* options（FieldOptions, 可选）: 字段选项。 */ -}}
  {{- $_optionsRaw := include "base.get" (list . "options") -}}
  {{- if ne (trim $_optionsRaw) "" -}}
    {{- $_optionsParsed := $_optionsRaw | fromYaml -}}
    {{- if eq (include "base.isFromYamlError" $_optionsParsed) "true" -}}
      {{- fail "[kustomize.definitions.replacementSource] options: must be object type" -}}
    {{- end -}}
    {{- if $_optionsParsed -}}
      {{- $_options := include "kustomize.definitions.fieldOptions" $_optionsParsed | fromYaml -}}
      {{- if eq (include "base.isFromYamlError" $_options) "true" -}}
        {{- fail "[kustomize.definitions.replacementSource] options: kustomize.definitions.fieldOptions returned invalid YAML" -}}
      {{- end -}}
      {{- if $_options -}}
        {{- include "base.field" (list "options" $_options "base.map") -}}
      {{- end -}}
    {{- end -}}
  {{- end -}}
{{- end }}
