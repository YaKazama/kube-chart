{{- /*
  渲染 nginx access_log 指令。

  行为: path 必填且为 TOKEN 或 off；format 可选字符串；输出单行指令。
  边界: 只输出当前上下文；非法输入中断。
  入参: map，包含必填 path、可选 format。
  返回值: 一行 nginx 指令或空输出。
  示例: {{- include "nginx-config.definitions.accessLog" (dict "path" "/var/log/nginx/access.log") }}
*/ -}}
{{- define "nginx-config.definitions.accessLog" -}}
  {{- $rootCtx := . }}
  {{- if not (kindIs "map" .) }}
    {{- fail (printf "[nginx-config.definitions.accessLog] context: expected map type, got '%s'" (kindOf .)) }}
  {{- end }}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $path := include "base.string.normalize" (include "base.get" (list $rootCtx "path" (dict "required" true))) | trim }}
  {{- $format := include "base.string.normalize" (include "base.get" (list $rootCtx "format")) | trim }}
  {{- if ne $path "off" }}
    {{- $_ := include "base.string.verify" (list $path $const.NGINX.TOKEN) }}
  {{- end }}
  {{- if $format }}
    {{- $_ := include "base.string.verify" (list $format $const.NGINX.IDENT) }}
    {{- printf "access_log %s %s;" $path $format }}
  {{- else }}
    {{- printf "access_log %s;" $path }}
  {{- end }}
{{- end }}
