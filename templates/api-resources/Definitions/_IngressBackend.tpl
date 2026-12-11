{{- /*
  渲染 Kubernetes IngressBackend 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - resource (TypedLocalObjectReference, 可选): 非空对象时委托 definitions.typedLocalObjectReference 渲染。
    - service (IngressServiceBackend, 可选): 非空对象时委托 definitions.ingressServiceBackend 渲染。

  边界:
    - 只输出 resource 或 service 之一，不包含 backend 父键、status 或其他字段。
    - resource 与 service 互斥必填：同时非空或同时为空时中断；空对象按未提供处理。
    - 非对象字段由 base.get 的 map 分派中断；子模板返回非法 YAML 或空输出时中断。
    - 除 resource、service 及其同级别名以外的入参字段静默忽略。

  入参: 上下文 map，可包含以下字段:
    - resource (TypedLocalObjectReference, 可选) 同命名空间内的被引用对象
    - service  (IngressServiceBackend, 可选)    被引用 Service

  返回值: 可嵌入 IngressBackend 位置的 YAML 字段片段。

  示例:
    {{- include "definitions.ingressBackend" (dict "resource" (dict "kind" "ConfigMap" "name" "cfg")) }}
    {{- include "definitions.ingressBackend" (dict "service" (dict "name" "web" "port" (dict "number" 80))) }}
*/ -}}
{{- define "definitions.ingressBackend" -}}
  {{- /* resource（TypedLocalObjectReference, 可选）: 解析为 map，非空时委托 definitions.typedLocalObjectReference 渲染。 */ -}}
  {{- $resource := include "base.get" (list . "resource") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $resource) "true" }}
    {{- fail "[definitions.ingressBackend] resource: must be object type" }}
  {{- end }}

  {{- /* service（IngressServiceBackend, 可选）: 解析为 map，非空时委托 definitions.ingressServiceBackend 渲染。 */ -}}
  {{- $service := include "base.get" (list . "service") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $service) "true" }}
    {{- fail "[definitions.ingressBackend] service: must be object type" }}
  {{- end }}

  {{- if and $resource $service }}
    {{- fail "[definitions.ingressBackend] resource: mutually exclusive with service" }}
  {{- end }}
  {{- if not (or $resource $service) }}
    {{- fail "[definitions.ingressBackend] resource: required when service is not set" }}
  {{- end }}

  {{- if $resource }}
    {{- $rendered := include "definitions.typedLocalObjectReference" $resource | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $rendered) "true" }}
      {{- fail "[definitions.ingressBackend] resource: definitions.typedLocalObjectReference returned invalid YAML" }}
    {{- end }}
    {{- if not $rendered }}
      {{- fail "[definitions.ingressBackend] resource: definitions.typedLocalObjectReference returned empty output" }}
    {{- end }}
    {{- include "base.field" (list "resource" $rendered "base.map") }}

  {{- else }}
    {{- $rendered := include "definitions.ingressServiceBackend" $service | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $rendered) "true" }}
      {{- fail "[definitions.ingressBackend] service: definitions.ingressServiceBackend returned invalid YAML" }}
    {{- end }}
    {{- if not $rendered }}
      {{- fail "[definitions.ingressBackend] service: definitions.ingressServiceBackend returned empty output" }}
    {{- end }}
    {{- include "base.field" (list "service" $rendered "base.map") }}
  {{- end }}
{{- end }}
