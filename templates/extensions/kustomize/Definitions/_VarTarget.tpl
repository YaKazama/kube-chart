{{- /*
  渲染 Kustomize Var 目标对象字段片段。

  行为 (按字段顺序):
    - apiVersion (string, 可选): 资源 API 版本。
    - group (string, 可选): 资源组。
    - version (string, 可选): 资源版本。
    - kind (string, 可选): 资源类型。
    - name (string, 必填): 资源名称。
    - namespace (string, 可选): 资源命名空间。

  边界: 只输出目标对象字段片段，不输出外层键；保留 apiVersion 与 group/version 并存输入，不消解优先级。
  入参: Var 目标对象字段 map。
  返回值: 可由 fromYaml 解析的 YAML 字段片段；非法配置中断渲染。
  示例: {{- include "kustomize.definitions.varTarget" (dict "apiVersion" "v1" "kind" "Service" "name" "web") }}
*/ -}}
{{- define "kustomize.definitions.varTarget" -}}
  {{- /* apiVersion（string, 可选）: 资源 API 版本。 */ -}}
  {{- $_apiVersionRaw := include "base.get" (list . "apiVersion") -}}
  {{- $apiVersion := include "base.string.normalize" $_apiVersionRaw | trim -}}
  {{- if $apiVersion -}}
    {{- include "base.field" (list "apiVersion" $apiVersion) -}}
  {{- end -}}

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

  {{- /* name（string, 必填）: 资源名称。 */ -}}
  {{- $_nameProbe := include "base.get" (list . "name") -}}
  {{- if eq (trim $_nameProbe) "" -}}
    {{- fail "[kustomize.definitions.varTarget] name: required field is missing or empty" -}}
  {{- end -}}
  {{- $_nameRaw := include "base.get" (list . "name" (dict "required" true)) -}}
  {{- $name := include "base.string.normalize" $_nameRaw | trim -}}
  {{- if eq $name "" -}}
    {{- fail "[kustomize.definitions.varTarget] name: required non-empty string" -}}
  {{- end -}}
  {{- include "base.field" (list "name" $name) -}}

  {{- /* namespace（string, 可选）: 资源命名空间。 */ -}}
  {{- $_namespaceRaw := include "base.get" (list . "namespace") -}}
  {{- $namespace := include "base.string.normalize" $_namespaceRaw | trim -}}
  {{- if $namespace -}}
    {{- include "base.field" (list "namespace" $namespace) -}}
  {{- end -}}
{{- end }}
