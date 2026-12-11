{{- /*
  渲染 Kubernetes IngressRule 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - host (string, 必填): 按 YAML 标量语义解码并 trim，缺失或为空时中断；允许 * 作为唯一最左标签的 DNS-1123 子域名，拒绝 IP 与非官方字符；以带引号标量输出。
    - http (HTTPIngressRuleValue, 必填): 缺失、null 或空对象时中断；非空时委托 definitions.httpIngressRuleValue 渲染。

  边界:
    - 只输出 host 与 http，不包含 rules 父键、status 或其他字段。
    - host 为 *、a.*.com、IPv4 字面量、含下划线或空字符串时中断。
    - http 非对象时以解析错误中断；空对象由 base.get 必填校验中断。
    - 除 host、http 及其同级别名以外的入参字段静默忽略。

  入参: 上下文 map，可包含以下字段:
    - host (string, 必填)                 完全限定域名，可带单个最左 * 标签
    - http (HTTPIngressRuleValue, 必填)   该主机下的路径规则

  返回值: 可嵌入 IngressSpec.rules 元素的 YAML 字段片段。

  示例:
    {{- include "definitions.ingressRule" (dict "host" "*.foo.com" "http" (dict "paths" (list (dict "path" "/api" "pathType" "Prefix" "backend" (dict "service" (dict "name" "web" "port" (dict "number" 80))))))) }}
*/ -}}
{{- define "definitions.ingressRule" -}}
  {{- $const := include "base.env" "" | fromYaml }}

  {{- /* host（string, 必填）: 解码并 trim 后判空，剥离可选 *. 前缀后拒绝 IPv4 并按 DNS-1123 子域名校验。 */ -}}
  {{- $host := include "base.string.normalize" (include "base.get" (list . "host" (dict "required" true))) | trim }}
  {{- if not $host }}
    {{- fail "[definitions.ingressRule] host: required field is missing or empty" }}
  {{- end }}
  {{- $domain := $host | trimPrefix "*." }}
  {{- if mustRegexMatch $const.NET.IPV4 $domain }}
    {{- fail (printf "[definitions.ingressRule] host: '%s' must not be an IP address" $host) }}
  {{- end }}
  {{- $_ := include "base.rfc" (list $domain "1123sub") }}
  {{- include "base.field" (list "host" $host "quote") }}

  {{- /* http（HTTPIngressRuleValue, 必填）: 必填非空对象，委托 definitions.httpIngressRuleValue 渲染。 */ -}}
  {{- $http := include "base.get" (list . "http" (dict "required" true)) | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $http) "true" }}
    {{- fail "[definitions.ingressRule] http: must be object type" }}
  {{- end }}
  {{- $httpRendered := include "definitions.httpIngressRuleValue" $http | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $httpRendered) "true" }}
    {{- fail "[definitions.ingressRule] http: definitions.httpIngressRuleValue returned invalid YAML" }}
  {{- end }}
  {{- if not $httpRendered }}
    {{- fail "[definitions.ingressRule] http: definitions.httpIngressRuleValue returned empty output" }}
  {{- end }}
  {{- include "base.field" (list "http" $httpRendered "base.map") }}
{{- end }}
