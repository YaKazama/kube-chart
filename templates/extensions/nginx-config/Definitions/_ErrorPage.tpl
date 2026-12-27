{{- /*
  渲染 error_page 指令。

  行为: codes 必填 400-599 整数数组；uri 必填非空；输出 error_page <codes> <uri>;。
  边界: 只输出当前指令；空 codes 或越界中断。
  入参: map，包含必填 codes、uri。
  返回值: 一行 nginx 指令。
  示例: {{- include "nginx-config.definitions.errorPage" (dict "codes" (list 404) "uri" "/404.html") }}
*/ -}}
{{- define "nginx-config.definitions.errorPage" -}}
  {{- $rootCtx := . }}
  {{- if not (kindIs "map" .) }}
    {{- fail (printf "[nginx-config.definitions.errorPage] context: expected map type, got '%s'" (kindOf .)) }}
  {{- end }}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $codes := include "base.get" (list $rootCtx "codes" (dict "required" true)) | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $codes) "true" }}
    {{- fail "[nginx-config.definitions.errorPage] codes: must be array type" }}
  {{- end }}
  {{- if not $codes }}
    {{- fail "[nginx-config.definitions.errorPage] codes: required non-empty array" }}
  {{- end }}
  {{- $codeTexts := list }}
  {{- range $code := $codes }}
    {{- $raw := include "base.scalar.int" (toString $code) }}
    {{- if eq $raw "" }}
      {{- fail "[nginx-config.definitions.errorPage] codes: items must be integers" }}
    {{- end }}
    {{- $_ := include "base.int.range" (list (atoi $raw) 400 599) }}
    {{- $codeTexts = append $codeTexts $raw }}
  {{- end }}
  {{- $uri := include "base.string.normalize" (include "base.get" (list $rootCtx "uri" (dict "required" true))) | trim }}
  {{- if eq $uri "" }}
    {{- fail "[nginx-config.definitions.errorPage] uri: required non-empty string" }}
  {{- end }}
  {{- printf "error_page %s %s;" (join " " $codeTexts) $uri }}
{{- end }}
