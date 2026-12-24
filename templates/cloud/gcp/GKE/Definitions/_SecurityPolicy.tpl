{{- /*
  渲染 GCP GKE SecurityPolicy 字段片段。

  行为:
    - name (string, 必填): 显式空字符串渲染为 ""，非空时去除首尾空白输出。

  边界: 只输出当前层字段；name 缺失、null、仅空白或非字符串时中断；未定义键忽略。

  入参: SecurityPolicy 原生对象 map，包含 name。

  返回值: SecurityPolicy 的 YAML 字段片段。

  示例:
    {{- include "gcp.gke.definitions.securityPolicy" (dict "name" "example-security-policy") }}
*/ -}}
{{- define "gcp.gke.definitions.securityPolicy" -}}
  {{- /* name (string, 必填): 安全政策名称。 */ -}}
  {{- $name := include "base.string.normalize" (include "base.get" (list . "name")) | trim }}
  {{- if eq $name "" }}
    {{- if and (hasKey . "name") (kindIs "string" (get . "name")) (eq (get . "name") "") }}
      {{- include "base.field" (list "name" "" "base.string.empty") }}
    {{- else }}
      {{- fail "[gcp.gke.definitions.securityPolicy] name: required string field is missing or empty" }}
    {{- end }}
  {{- else }}
    {{- include "base.field" (list "name" $name "base.rawString") }}
  {{- end }}
{{- end }}
