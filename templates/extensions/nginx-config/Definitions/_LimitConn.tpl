{{- /*
  渲染 limit_conn 指令（http / stream 共用）。

  行为: zone 必填标识符；limit 必填正整数；输出 limit_conn 指令。
  边界: 只输出一条指令；非法输入中断。
  入参: map，包含必填 zone、limit。
  返回值: 一行 nginx 指令。
  示例: {{- include "nginx-config.definitions.limitConn" (dict "zone" "perip" "limit" 20) }}
*/ -}}
{{- define "nginx-config.definitions.limitConn" -}}
  {{- $rootCtx := . }}
  {{- if not (kindIs "map" .) }}
    {{- fail (printf "[nginx-config.definitions.limitConn] context: expected map type, got '%s'" (kindOf .)) }}
  {{- end }}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $zone := include "base.string.normalize" (include "base.get" (list $rootCtx "zone" (dict "required" true))) | trim }}
  {{- $_ := include "base.string.verify" (list $zone $const.NGINX.IDENT) }}
  {{- $limit := include "base.scalar.int" (include "base.get" (list $rootCtx "limit" (dict "required" true))) }}
  {{- if eq $limit "" }}
    {{- fail "[nginx-config.definitions.limitConn] limit: required non-empty integer" }}
  {{- end }}
  {{- $_ := include "base.int.range" (list (atoi $limit) 1) }}
  {{- printf "limit_conn %s %s;" $zone $limit }}
{{- end }}
