{{- /*
  渲染 limit_req_zone 指令。

  行为: name 标识符、key 变量、size SIZE、rate RATE 均必填；输出 limit_req_zone。
  边界: 只输出一条指令；非法输入中断。
  入参: map，包含必填 name、key、size、rate。
  返回值: 一行 nginx 指令。
  示例: {{- include "nginx-config.http.limitReqZone" (dict "name" "api" "key" "$binary_remote_addr" "size" "10m" "rate" "10r/s") }}
*/ -}}
{{- define "nginx-config.http.limitReqZone" -}}
  {{- $rootCtx := . }}
  {{- if not (kindIs "map" .) }}
    {{- fail (printf "[nginx-config.http.limitReqZone] context: expected map type, got '%s'" (kindOf .)) }}
  {{- end }}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $name := include "base.string.normalize" (include "base.get" (list $rootCtx "name" (dict "required" true))) | trim }}
  {{- $key := include "base.string.normalize" (include "base.get" (list $rootCtx "key" (dict "required" true))) | trim }}
  {{- $size := include "base.string.normalize" (include "base.get" (list $rootCtx "size" (dict "required" true))) | trim }}
  {{- $rate := include "base.string.normalize" (include "base.get" (list $rootCtx "rate" (dict "required" true))) | trim }}
  {{- $_ := include "base.string.verify" (list $name $const.NGINX.IDENT) }}
  {{- $_ := include "base.string.verify" (list $key $const.NGINX.VARIABLE) }}
  {{- $_ := include "base.string.verify" (list $size $const.NGINX.SIZE) }}
  {{- $_ := include "base.string.verify" (list $rate $const.NGINX.RATE) }}
  {{- printf "limit_req_zone %s zone=%s:%s rate=%s;" $key $name $size $rate }}
{{- end }}
