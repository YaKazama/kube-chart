{{- /*
  渲染 Kubernetes HTTPIngressPath 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - backend (IngressBackend, 必填): 缺失、null 或空对象时中断；非空时委托 definitions.ingressBackend 渲染。
    - path (string, 可选): 按 YAML 标量语义解码并 trim；非空时必须以 / 开头，以带引号标量输出；为空时不输出。
    - pathType (string, 必填): 大小写不敏感匹配 Exact、Prefix、ImplementationSpecific，归一化为官方拼写后以带引号标量输出。

  边界:
    - 只输出 backend、path、pathType，不包含 paths 父键、status 或其他字段。
    - backend 非对象时以解析错误中断；空对象由 base.get 必填校验中断。
    - path 不以 / 开头或 pathType 不在枚举内时中断。
    - 除三个字段及其同级别名以外的入参字段静默忽略。

  入参: 上下文 map，可包含以下字段:
    - backend  (IngressBackend, 必填) 请求转发的目标后端
    - path     (string, 可选)         匹配的请求路径前缀
    - pathType (string, 必填)         路径匹配方式

  返回值: 可嵌入 HTTPIngressRuleValue.paths 元素的 YAML 字段片段。

  示例:
    {{- include "definitions.httpIngressPath" (dict "path" "/api" "pathType" "Prefix" "backend" (dict "service" (dict "name" "web" "port" (dict "number" 80)))) }}
*/ -}}
{{- define "definitions.httpIngressPath" -}}
  {{- /* backend（IngressBackend, 必填）: 必填非空对象，委托 definitions.ingressBackend 渲染。 */ -}}
  {{- $backend := include "base.get" (list . "backend" (dict "required" true)) | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $backend) "true" }}
    {{- fail "[definitions.httpIngressPath] backend: must be object type" }}
  {{- end }}
  {{- $backendRendered := include "definitions.ingressBackend" $backend | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $backendRendered) "true" }}
    {{- fail "[definitions.httpIngressPath] backend: definitions.ingressBackend returned invalid YAML" }}
  {{- end }}
  {{- if not $backendRendered }}
    {{- fail "[definitions.httpIngressPath] backend: definitions.ingressBackend returned empty output" }}
  {{- end }}

  {{- /* pathType（string, 必填）: 解码并 trim 后大小写不敏感归一化为官方枚举，再以带引号标量输出。 */ -}}
  {{- $pathType := include "base.string.normalize" (include "base.get" (list . "pathType" (dict "required" true))) | trim }}
  {{- if not $pathType }}
    {{- fail "[definitions.httpIngressPath] pathType: required field is missing or empty" }}
  {{- end }}
  {{- $allows := list "Exact" "Prefix" "ImplementationSpecific" }}
  {{- $pathType = include "base.string.enum" (list $pathType $allows) }}

  {{- /* path（string, 可选）: 解码并 trim 后判空，非空时必须以 / 开头并以带引号标量输出。 */ -}}
  {{- $path := include "base.string.normalize" (include "base.get" (list . "path")) | trim }}
  {{- if $path }}
    {{- if not (hasPrefix "/" $path) }}
      {{- fail (printf "[definitions.httpIngressPath] path: '%s' must begin with '/'" $path) }}
    {{- end }}
  {{- end }}

  {{- include "base.field" (list "backend" $backendRendered "base.map") }}
  {{- if $path }}
    {{- include "base.field" (list "path" $path "quote") }}
  {{- end }}
  {{- include "base.field" (list "pathType" $pathType "quote" $allows) }}
{{- end }}
