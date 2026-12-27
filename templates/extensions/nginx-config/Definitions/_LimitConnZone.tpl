{{- /*
  渲染 limit_conn_zone（http / stream 共用）。

  行为: name 为标识符，key 为 nginx 变量，size 为 SIZE；输出 limit_conn_zone 指令。
  边界: 只输出一条指令；非法输入中断。
  入参: map，包含必填 name、key、size。
  返回值: 一行 nginx 指令。
  示例: {{- include "nginx-config.definitions.limitConnZone" (dict "name" "perip" "key" "$binary_remote_addr" "size" "10m") }}
*/ -}}
{{- define "nginx-config.definitions.limitConnZone" -}}
  {{- $rootCtx := . }}
  {{- if not (kindIs "map" .) }}
    {{- fail (printf "[nginx-config.definitions.limitConnZone] context: expected map type, got '%s'" (kindOf .)) }}
  {{- end }}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $name := include "base.string.normalize" (include "base.get" (list $rootCtx "name" (dict "required" true))) | trim }}
  {{- $key := include "base.string.normalize" (include "base.get" (list $rootCtx "key" (dict "required" true))) | trim }}
  {{- $size := include "base.string.normalize" (include "base.get" (list $rootCtx "size" (dict "required" true))) | trim }}
  {{- $_ := include "base.string.verify" (list $name $const.NGINX.IDENT) }}
  {{- $_ := include "base.string.verify" (list $key $const.NGINX.VARIABLE) }}
  {{- $_ := include "base.string.verify" (list $size $const.NGINX.SIZE) }}
  {{- printf "limit_conn_zone %s zone=%s:%s;" $key $name $size }}
{{- end }}
