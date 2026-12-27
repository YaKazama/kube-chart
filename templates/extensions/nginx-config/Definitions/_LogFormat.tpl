{{- /*
  渲染单条 nginx log_format 指令。

  行为: 读取 name 与 format，校验 name 为标识符，按单引号块输出 log_format。
  边界: 只输出一条指令，不输出分号之外的上下文；非法输入中断。
  入参: map，包含必填 name、format。
  返回值: 一行 nginx 指令；缺失或非法时中断。
  示例: {{- include "nginx-config.definitions.logFormat" (dict "name" "main" "format" "$remote_addr") }}
*/ -}}
{{- define "nginx-config.definitions.logFormat" -}}
  {{- $rootCtx := . }}
  {{- if not (kindIs "map" .) }}
    {{- fail (printf "[nginx-config.definitions.logFormat] context: expected map type, got '%s'" (kindOf .)) }}
  {{- end }}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $name := include "base.string.normalize" (include "base.get" (list $rootCtx "name" (dict "required" true))) | trim }}
  {{- $format := include "base.string.normalize" (include "base.get" (list $rootCtx "format" (dict "required" true))) | trim }}
  {{- $_ := include "base.string.verify" (list $name $const.NGINX.IDENT) }}
  {{- $escaped := replace "'" "\\'" $format }}
  {{- printf "log_format %s '%s';" $name $escaped }}
{{- end }}
