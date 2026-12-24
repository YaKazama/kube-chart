{{- /*
  渲染 GCP GKE IAPOauthClientCredentials 字段片段。

  行为:
    - secretName (string, 必填): 非空时去除首尾空白输出。

  边界: 只输出当前层字段；secretName 缺失、null、空白或非字符串时中断；未定义键忽略。

  入参: IAPOauthClientCredentials 原生对象 map，包含 secretName。

  返回值: IAPOauthClientCredentials 的 YAML 字段片段。

  示例:
    {{- include "gcp.gke.definitions.iapOauthClientCredentials" (dict "secretName" "my-secret") }}
*/ -}}
{{- define "gcp.gke.definitions.iapOauthClientCredentials" -}}
  {{- /* secretName (string, 必填): 保存 OAuth 客户端凭据的 Secret 名称。 */ -}}
  {{- $secretName := include "base.string.normalize" (include "base.get" (list . "secretName" (dict "required" true))) | trim }}
  {{- if not $secretName }}
    {{- fail "[gcp.gke.definitions.iapOauthClientCredentials] secretName: required string field must not be empty" }}
  {{- end }}
  {{- include "base.field" (list "secretName" $secretName "base.rawString") }}
{{- end }}
