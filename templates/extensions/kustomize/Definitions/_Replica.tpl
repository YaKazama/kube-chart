{{- /*
  渲染 Kustomize Replica 字段片段。

  行为 (按字段顺序):
    - name (string, 必填): 目标资源名称。
    - count (integer, 必填): 副本数，非负整数，显式 0 输出。

  边界: 只输出 Replica 字段片段，不输出外层键；负数、小数与非整数输入中断。
  入参: Replica 字段 map。
  返回值: 可由 fromYaml 解析的 YAML 字段片段；非法配置中断渲染。
  示例: {{- include "kustomize.definitions.replica" (dict "name" "web" "count" 3) }}
*/ -}}
{{- define "kustomize.definitions.replica" -}}
  {{- /* name（string, 必填）: 目标资源名称。 */ -}}
  {{- $_nameProbe := include "base.get" (list . "name") -}}
  {{- if eq (trim $_nameProbe) "" -}}
    {{- fail "[kustomize.definitions.replica] name: required field is missing or empty" -}}
  {{- end -}}
  {{- $_nameRaw := include "base.get" (list . "name" (dict "required" true)) -}}
  {{- $name := include "base.string.normalize" $_nameRaw | trim -}}
  {{- if eq $name "" -}}
    {{- fail "[kustomize.definitions.replica] name: required non-empty string" -}}
  {{- end -}}
  {{- include "base.field" (list "name" $name) -}}

  {{- /* count（integer, 必填）: 副本数。 */ -}}
  {{- $_countProbe := include "base.get" (list . "count") -}}
  {{- if eq (trim $_countProbe) "" -}}
    {{- fail "[kustomize.definitions.replica] count: required field is missing or empty" -}}
  {{- end -}}
  {{- $_countRaw := include "base.get" (list . "count" (dict "required" true)) -}}
  {{- $_countText := include "base.scalar.int" $_countRaw -}}
  {{- $count := int $_countText -}}
  {{- if lt $count 0 -}}
    {{- fail (printf "[kustomize.definitions.replica] count: expected non-negative integer, got '%d'" $count) -}}
  {{- end -}}
  {{- include "base.field" (list "count" $count "base.int") -}}
{{- end }}
