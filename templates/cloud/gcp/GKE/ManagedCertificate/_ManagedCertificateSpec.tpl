{{- /*
  渲染 GCP GKE ManagedCertificateSpec 字段片段。

  行为:
    - domains (string array, 必填): 非空字符串数组，逐项去除首尾空白后校验为 FQDN（合法域名标签且至少包含一个 `.`），保持输入顺序输出。

  边界: 只输出当前层字段；domains 缺失、null、空字符串、非数组、空数组、含非字符串元素或非法域名时中断；未定义键忽略。

  入参: 与 ObjectMeta 字段同层的 ManagedCertificateSpec 原生 map，包含 domains。

  返回值: ManagedCertificateSpec 的 YAML 字段片段。

  示例:
    {{- include "gcp.gke.managedCertificate.managedCertificateSpec" (dict "domains" (list "example.com")) }}
*/ -}}
{{- define "gcp.gke.managedCertificate.managedCertificateSpec" -}}
  {{- /* domains (string array, 必填): 证书覆盖的完整限定域名列表。 */ -}}
  {{- $domains := list }}
  {{- $_domainsRaw := include "base.get" (list . "domains" (dict "required" true)) }}
  {{- $_domainsParsed := $_domainsRaw | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_domainsParsed) "true" }}
    {{- fail "[gcp.gke.managedCertificate.managedCertificateSpec] domains: must be non-empty domain array" }}
  {{- end }}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- range $_item := $_domainsParsed }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail "[gcp.gke.managedCertificate.managedCertificateSpec] domains: each item must be string" }}
    {{- end }}
    {{- $_domain := trim $_item }}
    {{- if or (eq $_domain "") (not (contains "." $_domain)) (not (mustRegexMatch $const.NET.DOMAIN_NAME $_domain)) }}
      {{- fail "[gcp.gke.managedCertificate.managedCertificateSpec] domains: item must be a valid FQDN" }}
    {{- end }}
    {{- $domains = mustAppend $domains $_domain }}
  {{- end }}
  {{- include "base.field" (list "domains" $domains "base.slice") }}
{{- end }}
