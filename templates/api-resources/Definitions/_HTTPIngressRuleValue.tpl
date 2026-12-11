{{- /*
  渲染 Kubernetes HTTPIngressRuleValue 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - paths (HTTPIngressPath array, 必填): 缺失、null 或空数组时中断；每个元素必须为非空对象，委托 definitions.httpIngressPath 渲染；渲染前去重与去空。

  边界:
    - 只输出 paths，不包含 http 父键、status 或其他字段。
    - 元素非对象、子模板输出非法 YAML 或去重去空后为空时中断。
    - 除 paths 及其同级别名以外的入参字段静默忽略。

  入参: 上下文 map，可包含以下字段:
    - paths (HTTPIngressPath array, 必填) 映射请求到后端的路径集合

  返回值: 可嵌入 IngressRule.http 的 YAML 字段片段。

  示例:
    {{- include "definitions.httpIngressRuleValue" (dict "paths" (list (dict "path" "/api" "pathType" "Prefix" "backend" (dict "service" (dict "name" "web" "port" (dict "number" 80)))))) }}
*/ -}}
{{- define "definitions.httpIngressRuleValue" -}}
  {{- /* paths（HTTPIngressPath array, 必填）: 解析为 array，逐元素校验并委托渲染，再统一去重去空。 */ -}}
  {{- $paths := include "base.get" (list . "paths" (dict "required" true)) | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $paths) "true" }}
    {{- fail "[definitions.httpIngressRuleValue] paths: must be array type" }}
  {{- end }}

  {{- $items := list }}
  {{- range $_path := $paths }}
    {{- if not (and (kindIs "map" $_path) $_path) }}
      {{- fail (printf "[definitions.httpIngressRuleValue] paths: each item must be non-empty object type, got '%s'" (kindOf $_path)) }}
    {{- end }}
    {{- $_rendered := include "definitions.httpIngressPath" $_path | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail "[definitions.httpIngressRuleValue] paths: definitions.httpIngressPath returned invalid YAML" }}
    {{- end }}
    {{- $items = mustAppend $items $_rendered }}
  {{- end }}

  {{- $items = mustWithout (mustUniq $items) (dict) }}
  {{- if not $items }}
    {{- fail "[definitions.httpIngressRuleValue] paths: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "paths" $items "base.slice") }}
{{- end }}
