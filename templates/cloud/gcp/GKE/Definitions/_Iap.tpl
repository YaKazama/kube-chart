{{- /*
  渲染 GCP GKE IAP 字段片段。

  行为 (按字段顺序):
    - enabled (boolean, 必填): 显式 true/false 输出，缺失、null、空字符串或仅空白时中断。
    - oauthclientCredentials (IAPOauthClientCredentials, 可选): 委托 iapOauthClientCredentials 渲染。

  边界: 只输出当前层字段；enabled 缺失、字段类型非法或子模板输出非法时中断；未定义键忽略。

  入参: IAP 原生对象 map，包含 enabled 与可选 oauthclientCredentials。

  返回值: IAP 的 YAML 字段片段。

  示例:
    {{- include "gcp.gke.definitions.iap" (dict "enabled" true "oauthclientCredentials" (dict "secretName" "my-secret")) }}
*/ -}}
{{- define "gcp.gke.definitions.iap" -}}
  {{- /* enabled (boolean, 必填): 是否启用 Identity-Aware Proxy。 */ -}}
  {{- $enabled := include "base.scalar.bool" (include "base.get" (list . "enabled" (dict "required" true)) | trim) }}
  {{- if not $enabled }}
    {{- fail "[gcp.gke.definitions.iap] enabled: required boolean field must not be empty" }}
  {{- end }}
  {{- include "base.field" (list "enabled" $enabled "base.bool") }}

  {{- /* oauthclientCredentials (IAPOauthClientCredentials, 可选): 自定义 OAuth 客户端凭据。 */ -}}
  {{- $_oauthclientCredentialsRaw := include "base.get" (list . "oauthclientCredentials") }}
  {{- $_oauthclientCredentialsParsed := $_oauthclientCredentialsRaw | fromYaml }}
  {{- if or (eq (include "base.isFromYamlError" $_oauthclientCredentialsParsed) "true") (not (kindIs "map" $_oauthclientCredentialsParsed)) }}
    {{- $_oauthclientCredentialsScalar := include "base.scalar" $_oauthclientCredentialsRaw | fromYaml }}
    {{- if not (and (eq $_oauthclientCredentialsScalar.kind "string") (eq (trim $_oauthclientCredentialsScalar.value) "")) }}
      {{- fail "[gcp.gke.definitions.iap] oauthclientCredentials: must be object type" }}
    {{- end }}
  {{- else if $_oauthclientCredentialsParsed }}
    {{- $_oauthclientCredentialsChild := include "gcp.gke.definitions.iapOauthClientCredentials" $_oauthclientCredentialsParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_oauthclientCredentialsChild) "true" }}
      {{- fail "[gcp.gke.definitions.iap] oauthclientCredentials: invalid YAML output from gcp.gke.definitions.iapOauthClientCredentials" }}
    {{- end }}
    {{- if not (kindIs "map" $_oauthclientCredentialsChild) }}
      {{- fail "[gcp.gke.definitions.iap] oauthclientCredentials: must be object type" }}
    {{- end }}
    {{- if $_oauthclientCredentialsChild }}
      {{- include "base.field" (list "oauthclientCredentials" $_oauthclientCredentialsChild "base.map") }}
    {{- end }}
  {{- end }}
{{- end }}
