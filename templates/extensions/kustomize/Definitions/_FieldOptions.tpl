{{- /*
  渲染 Kustomize FieldOptions 字段片段。

  行为 (按字段顺序):
    - delimiter (string, 可选): 拆分/拼接字段使用的分隔符。
    - index (integer, 可选): 拆分后使用的位置，允许负数，显式 0 输出。
    - create (boolean, 可选): 目标字段缺失时是否创建，显式 false 输出。
    - encoding (string, 可选): 预留编码字段，原样透传。

  边界: 只输出 FieldOptions 字段片段，不输出外层键；不校验字段路径与优化结果。
  入参: FieldOptions 字段 map。
  返回值: 可由 fromYaml 解析的 YAML 字段片段；全部缺失时返回空输出。
  示例: {{- include "kustomize.definitions.fieldOptions" (dict "index" 1) }}
*/ -}}
{{- define "kustomize.definitions.fieldOptions" -}}
  {{- /* delimiter（string, 可选）: 拆分/拼接字段使用的分隔符。 */ -}}
  {{- $_delimiterRaw := include "base.get" (list . "delimiter") -}}
  {{- $delimiter := include "base.string.normalize" $_delimiterRaw | trim -}}
  {{- if $delimiter -}}
    {{- include "base.field" (list "delimiter" $delimiter "quote") -}}
  {{- end -}}

  {{- /* index（integer, 可选）: 拆分后使用的位置，允许负数。 */ -}}
  {{- $_indexRaw := include "base.get" (list . "index") | trim -}}
  {{- if $_indexRaw -}}
    {{- $index := int (include "base.signedInt" $_indexRaw) -}}
    {{- include "base.field" (list "index" $index "base.int") -}}
  {{- end -}}

  {{- /* create（boolean, 可选）: 目标字段缺失时是否创建。 */ -}}
  {{- $create := include "base.scalar.bool" (include "base.get" (list . "create") | trim) -}}
  {{- if $create -}}
    {{- include "base.field" (list "create" $create "base.bool") -}}
  {{- end -}}

  {{- /* encoding（string, 可选）: 预留编码字段。 */ -}}
  {{- $_encodingRaw := include "base.get" (list . "encoding") -}}
  {{- $encoding := include "base.string.normalize" $_encodingRaw | trim -}}
  {{- if $encoding -}}
    {{- include "base.field" (list "encoding" $encoding "quote") -}}
  {{- end -}}
{{- end }}
