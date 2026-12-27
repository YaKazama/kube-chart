{{- /*
  渲染 limit_req 指令（server / location 共用）。

  行为: zone 必填标识符；burst 可选非负整数；nodelay 可选布尔。
  边界: 只输出一条指令；非法输入中断。
  入参: map，包含必填 zone，可选 burst、nodelay。
  返回值: 一行 nginx 指令。
  示例: {{- include "nginx-config.definitions.limitReq" (dict "zone" "api" "burst" 20 "nodelay" true) }}
*/ -}}
{{- define "nginx-config.definitions.limitReq" -}}
  {{- $rootCtx := . }}
  {{- if not (kindIs "map" .) }}
    {{- fail (printf "[nginx-config.definitions.limitReq] context: expected map type, got '%s'" (kindOf .)) }}
  {{- end }}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $zone := include "base.string.normalize" (include "base.get" (list $rootCtx "zone" (dict "required" true))) | trim }}
  {{- $_ := include "base.string.verify" (list $zone $const.NGINX.IDENT) }}
  {{- $burst := include "base.scalar.int" (include "base.get" (list $rootCtx "burst")) }}
  {{- if ne $burst "" }}
    {{- $_ := include "base.int.range" (list (atoi $burst) 0) }}
  {{- end }}
  {{- $nodelay := include "base.scalar.bool" (include "base.get" (list $rootCtx "nodelay") | trim) }}
  {{- $parts := list (printf "limit_req zone=%s" $zone) }}
  {{- if ne $burst "" }}
    {{- $parts = append $parts (printf "burst=%s" $burst) }}
  {{- end }}
  {{- if eq $nodelay "true" }}
    {{- $parts = append $parts "nodelay" }}
  {{- end }}
  {{- printf "%s;" (join " " $parts) }}
{{- end }}
