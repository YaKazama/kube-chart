{{- /*
  渲染 nginx error_log 指令。

  行为: path 必填（路径或 stderr）；level 可选且为合法日志级别；输出单行指令。
  边界: 只输出当前上下文；非法输入中断。
  入参: map，包含必填 path、可选 level。
  返回值: 一行 nginx 指令。
  示例: {{- include "nginx-config.definitions.errorLog" (dict "path" "/var/log/nginx/error.log" "level" "warn") }}
*/ -}}
{{- define "nginx-config.definitions.errorLog" -}}
  {{- $rootCtx := . }}
  {{- if not (kindIs "map" .) }}
    {{- fail (printf "[nginx-config.definitions.errorLog] context: expected map type, got '%s'" (kindOf .)) }}
  {{- end }}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $path := include "base.string.normalize" (include "base.get" (list $rootCtx "path" (dict "required" true))) | trim }}
  {{- if ne $path "stderr" }}
    {{- $_ := include "base.string.verify" (list $path $const.NGINX.TOKEN) }}
  {{- end }}
  {{- $level := include "base.string.normalize" (include "base.get" (list $rootCtx "level")) | trim }}
  {{- if $level }}
    {{- $level = include "base.string.enum" (list $level (list "debug" "info" "notice" "warn" "error" "crit" "alert" "emerg")) }}
    {{- printf "error_log %s %s;" $path $level }}
  {{- else }}
    {{- printf "error_log %s;" $path }}
  {{- end }}
{{- end }}
