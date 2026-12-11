{{- /*
  渲染 Kubernetes IngressTLS 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - hosts (string array, 必填): 缺失、null 或空数组时中断；每个元素必须为 string，经 trim 后非空，允许 * 作为唯一最左标签的 DNS-1123 子域名，拒绝 IPv4；渲染前去重与去空。
    - secretName (string, 必填): 缺失或为空时中断；按 DNS-1123 子域名校验，以带引号标量输出。

  边界:
    - 只输出 hosts 与 secretName，不包含 tls 父键、status 或其他字段。
    - hosts 元素为 *、a.*.com、IPv4 字面量、含下划线或空串时中断。
    - 除 hosts、secretName 及其同级别名以外的入参字段静默忽略。

  入参: 上下文 map，可包含以下字段:
    - hosts      (string array, 必填) 使用该证书的主机名集合
    - secretName (string, 必填)       承载证书的 Secret 名称

  返回值: 可嵌入 IngressSpec.tls 元素的 YAML 字段片段。

  示例:
    {{- include "definitions.ingressTLS" (dict "secretName" "my-secret" "hosts" (list "*.foo.com" "bar.com")) }}
*/ -}}
{{- define "definitions.ingressTLS" -}}
  {{- $const := include "base.env" "" | fromYaml }}

  {{- /* hosts（string array, 必填）: 解析为 array，逐元素校验域名，再统一去重去空。 */ -}}
  {{- $sources := include "base.get" (list . "hosts" (dict "required" true)) | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $sources) "true" }}
    {{- fail "[definitions.ingressTLS] hosts: must be array type" }}
  {{- end }}
  {{- $hosts := list }}
  {{- range $host := $sources }}
    {{- if not (kindIs "string" $host) }}
      {{- fail (printf "[definitions.ingressTLS] hosts: each item must be string type, got '%s'" (kindOf $host)) }}
    {{- end }}
    {{- $value := trim $host }}
    {{- if $value }}
      {{- $domain := trimPrefix "*." $value }}
      {{- if mustRegexMatch $const.NET.IPV4 $domain }}
        {{- fail (printf "[definitions.ingressTLS] hosts: '%s' must not be an IP address" $value) }}
      {{- end }}
      {{- $_ := include "base.rfc" (list $domain "1123sub") }}
      {{- $hosts = mustAppend $hosts $value }}
    {{- end }}
  {{- end }}
  {{- $hosts = mustWithout (mustUniq $hosts) "" }}
  {{- if not $hosts }}
    {{- fail "[definitions.ingressTLS] hosts: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "hosts" $hosts "base.slice") }}

  {{- /* secretName（string, 必填）: 解码并 trim 后判空，非空时按 DNS-1123 子域名校验并以带引号标量输出。 */ -}}
  {{- $secretName := include "base.string.normalize" (include "base.get" (list . "secretName" (dict "required" true))) | trim }}
  {{- if not $secretName }}
    {{- fail "[definitions.ingressTLS] secretName: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "secretName" (include "base.rfc" (list $secretName "1123sub")) "quote") }}
{{- end }}
