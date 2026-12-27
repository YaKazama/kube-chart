{{- /*
  渲染 Kustomize Selector 字段片段。

  行为 (按字段顺序):
    - group (string, 可选): 资源组。
    - version (string, 可选): 资源版本。
    - kind (string, 可选): 资源类型。
    - name (string, 可选): 资源名称。
    - namespace (string, 可选): 资源命名空间。
    - labelSelector (string, 可选): 标签选择表达式。
    - annotationSelector (string, 可选): 注解选择表达式。

  边界: 只输出 Selector 字段片段，不输出外层键；不校验正则与选择器表达式。
  入参: Selector 字段 map。
  返回值: 可由 fromYaml 解析的 YAML 字段片段；全部缺失时返回空输出。
  示例: {{- include "kustomize.definitions.selector" (dict "kind" "Deployment") }}
*/ -}}
{{- define "kustomize.definitions.selector" -}}
  {{- /* group（string, 可选）: 资源组。 */ -}}
  {{- $_groupRaw := include "base.get" (list . "group") -}}
  {{- $group := include "base.string.normalize" $_groupRaw | trim -}}
  {{- if $group -}}
    {{- include "base.field" (list "group" $group) -}}
  {{- end -}}

  {{- /* version（string, 可选）: 资源版本。 */ -}}
  {{- $_versionRaw := include "base.get" (list . "version") -}}
  {{- $version := include "base.string.normalize" $_versionRaw | trim -}}
  {{- if $version -}}
    {{- include "base.field" (list "version" $version) -}}
  {{- end -}}

  {{- /* kind（string, 可选）: 资源类型。 */ -}}
  {{- $_kindRaw := include "base.get" (list . "kind") -}}
  {{- $kind := include "base.string.normalize" $_kindRaw | trim -}}
  {{- if $kind -}}
    {{- include "base.field" (list "kind" $kind) -}}
  {{- end -}}

  {{- /* name（string, 可选）: 资源名称。 */ -}}
  {{- $_nameRaw := include "base.get" (list . "name") -}}
  {{- $name := include "base.string.normalize" $_nameRaw | trim -}}
  {{- if $name -}}
    {{- include "base.field" (list "name" $name) -}}
  {{- end -}}

  {{- /* namespace（string, 可选）: 资源命名空间。 */ -}}
  {{- $_namespaceRaw := include "base.get" (list . "namespace") -}}
  {{- $namespace := include "base.string.normalize" $_namespaceRaw | trim -}}
  {{- if $namespace -}}
    {{- include "base.field" (list "namespace" $namespace) -}}
  {{- end -}}

  {{- /* labelSelector（string, 可选）: 标签选择表达式。 */ -}}
  {{- $_labelSelectorRaw := include "base.get" (list . "labelSelector") -}}
  {{- $labelSelector := include "base.string.normalize" $_labelSelectorRaw | trim -}}
  {{- if $labelSelector -}}
    {{- include "base.field" (list "labelSelector" $labelSelector) -}}
  {{- end -}}

  {{- /* annotationSelector（string, 可选）: 注解选择表达式。 */ -}}
  {{- $_annotationSelectorRaw := include "base.get" (list . "annotationSelector") -}}
  {{- $annotationSelector := include "base.string.normalize" $_annotationSelectorRaw | trim -}}
  {{- if $annotationSelector -}}
    {{- include "base.field" (list "annotationSelector" $annotationSelector) -}}
  {{- end -}}
{{- end }}
