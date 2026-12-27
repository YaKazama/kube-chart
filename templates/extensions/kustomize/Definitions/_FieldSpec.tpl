{{- /*
  渲染 Kustomize FieldSpec 字段片段。

  行为 (按字段顺序):
    - group (string, 可选): 资源组。
    - version (string, 可选): 资源版本。
    - kind (string, 可选): 资源类型。
    - path (string, 可选): 字段路径。
    - create (boolean, 可选): 字段缺失时是否创建，显式 false 输出。

  边界: 只输出 FieldSpec 字段片段，不输出外层键；不校验路径语法。
  入参: FieldSpec 字段 map。
  返回值: 可由 fromYaml 解析的 YAML 字段片段；全部缺失时返回空输出。
  示例: {{- include "kustomize.definitions.fieldSpec" (dict "path" "metadata/name" "create" true) }}
*/ -}}
{{- define "kustomize.definitions.fieldSpec" -}}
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

  {{- /* path（string, 可选）: 字段路径。 */ -}}
  {{- $_pathRaw := include "base.get" (list . "path") -}}
  {{- $path := include "base.string.normalize" $_pathRaw | trim -}}
  {{- if $path -}}
    {{- include "base.field" (list "path" $path) -}}
  {{- end -}}

  {{- /* create（boolean, 可选）: 字段缺失时是否创建。 */ -}}
  {{- $create := include "base.scalar.bool" (include "base.get" (list . "create") | trim) -}}
  {{- if $create -}}
    {{- include "base.field" (list "create" $create "base.bool") -}}
  {{- end -}}
{{- end }}
