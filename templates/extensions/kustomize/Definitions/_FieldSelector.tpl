{{- /*
  渲染 Kustomize Var FieldRef 字段片段。

  行为: 兼容 fieldPath 与 fieldpath 两种拼写；fieldPath 优先，仅在缺失或为空时读取 fieldpath；两者均非空且值不同则中断；输出键统一为 fieldPath。
  边界: 只输出 fieldref 对象字段片段，不输出外层键；不限制点分路径语法。
  入参: Var fieldref 字段 map。
  返回值: 可由 fromYaml 解析的 YAML 字段片段；空或仅含未知键时返回空输出。
  示例: {{- include "kustomize.definitions.fieldSelector" (dict "fieldPath" "metadata.name") }}
*/ -}}
{{- define "kustomize.definitions.fieldSelector" -}}
  {{- $_fieldPathRaw := include "base.get" (list . "fieldPath") -}}
  {{- $fieldPath := include "base.string.normalize" $_fieldPathRaw | trim -}}
  {{- $_fieldpathRaw := include "base.get" (list . "fieldpath") -}}
  {{- $fieldpath := include "base.string.normalize" $_fieldpathRaw | trim -}}

  {{- if and $fieldPath $fieldpath (ne $fieldPath $fieldpath) -}}
    {{- fail "[kustomize.definitions.fieldSelector] fieldPath: fieldPath and fieldpath conflict" -}}
  {{- end -}}

  {{- if $fieldPath -}}
    {{- include "base.field" (list "fieldPath" $fieldPath) -}}
  {{- else if $fieldpath -}}
    {{- include "base.field" (list "fieldPath" $fieldpath) -}}
  {{- end -}}
{{- end }}
