{{- /*
  渲染 GCP GKE RedirectToHttps 字段片段。

  行为 (按字段顺序):
    - enabled (boolean, 必填): 显式 true/false 输出，缺失、null、空字符串或仅空白时中断。
    - responseCodeName (string, 可选): 枚举 MOVED_PERMANENTLY_DEFAULT、FOUND、SEE_OTHER、TEMPORARY_REDIRECT、PERMANENT_REDIRECT，大小写不敏感归一化为官方拼写，缺失或空白省略。

  边界: 只输出当前层字段；enabled 缺失、字段类型非法或枚举非法时中断；未定义键忽略。

  入参: RedirectToHttps 原生对象 map，包含 enabled 与 responseCodeName。

  返回值: RedirectToHttps 的 YAML 字段片段。

  示例:
    {{- include "gcp.gke.definitions.redirectToHttps" (dict "enabled" true "responseCodeName" "FOUND") }}
*/ -}}
{{- define "gcp.gke.definitions.redirectToHttps" -}}
  {{- /* enabled (boolean, 必填): 是否启用 HTTP 到 HTTPS 重定向。 */ -}}
  {{- $enabled := include "base.scalar.bool" (include "base.get" (list . "enabled" (dict "required" true)) | trim) }}
  {{- if not $enabled }}
    {{- fail "[gcp.gke.definitions.redirectToHttps] enabled: required boolean field must not be empty" }}
  {{- end }}
  {{- include "base.field" (list "enabled" $enabled "base.bool") }}

  {{- /* responseCodeName (string, 可选): HTTP 到 HTTPS 重定向响应码枚举。 */ -}}
  {{- $responseCodeName := include "base.string.normalize" (include "base.get" (list . "responseCodeName")) | trim }}
  {{- if $responseCodeName }}
    {{- $responseCodes := list "MOVED_PERMANENTLY_DEFAULT" "FOUND" "SEE_OTHER" "TEMPORARY_REDIRECT" "PERMANENT_REDIRECT" }}
    {{- $responseCodeName = include "base.string.enum" (list $responseCodeName $responseCodes) }}
    {{- include "base.field" (list "responseCodeName" $responseCodeName "base.string" $responseCodes) }}
  {{- end }}
{{- end }}
