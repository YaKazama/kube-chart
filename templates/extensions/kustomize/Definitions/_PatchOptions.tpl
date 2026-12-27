{{- /*
  渲染 Kustomize PatchOptions 字段片段。

  行为 (按字段顺序):
    - allowNameChange (boolean, 可选): 是否允许修改资源名称。
    - allowKindChange (boolean, 可选): 是否允许修改资源类型。

  边界: 只输出 PatchOptions 字段片段，不输出外层键；显式 false 输出。
  入参: PatchOptions 字段 map。
  返回值: 可由 fromYaml 解析的 YAML 字段片段；全部缺失时返回空输出。
  示例: {{- include "kustomize.definitions.patchOptions" (dict "allowNameChange" true) }}
*/ -}}
{{- define "kustomize.definitions.patchOptions" -}}
  {{- /* allowNameChange（boolean, 可选）: 是否允许修改资源名称。 */ -}}
  {{- $allowNameChange := include "base.scalar.bool" (include "base.get" (list . "allowNameChange") | trim) -}}
  {{- if $allowNameChange -}}
    {{- include "base.field" (list "allowNameChange" $allowNameChange "base.bool") -}}
  {{- end -}}

  {{- /* allowKindChange（boolean, 可选）: 是否允许修改资源类型。 */ -}}
  {{- $allowKindChange := include "base.scalar.bool" (include "base.get" (list . "allowKindChange") | trim) -}}
  {{- if $allowKindChange -}}
    {{- include "base.field" (list "allowKindChange" $allowKindChange "base.bool") -}}
  {{- end -}}
{{- end }}
