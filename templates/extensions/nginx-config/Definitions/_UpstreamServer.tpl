{{- /*
  渲染 upstream 中的单条 server 指令。

  行为: address 必填；weight、maxFails、failTimeout 可选并校验范围/格式；backup、down 可选布尔。
  边界: 只输出一条 server 指令；非法输入中断。
  入参: map，包含必填 address，可选 weight、maxFails、failTimeout、backup、down。
  返回值: 一行 nginx 指令。
  示例: {{- include "nginx-config.definitions.upstreamServer" (dict "address" "app:8080" "weight" 1) }}
*/ -}}
{{- define "nginx-config.definitions.upstreamServer" -}}
  {{- $rootCtx := . }}
  {{- if not (kindIs "map" .) }}
    {{- fail (printf "[nginx-config.definitions.upstreamServer] context: expected map type, got '%s'" (kindOf .)) }}
  {{- end }}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $address := include "base.string.normalize" (include "base.get" (list $rootCtx "address" (dict "required" true))) | trim }}
  {{- $_ := include "base.string.verify" (list $address $const.NGINX.TOKEN) }}
  {{- $parts := list "server" $address }}
  {{- $weight := include "base.scalar.int" (include "base.get" (list $rootCtx "weight")) }}
  {{- if ne $weight "" }}
    {{- $_ := include "base.int.range" (list (atoi $weight) 1) }}
    {{- $parts = append $parts (printf "weight=%s" $weight) }}
  {{- end }}
  {{- $maxFails := include "base.scalar.int" (include "base.get" (list $rootCtx "maxFails")) }}
  {{- if ne $maxFails "" }}
    {{- $_ := include "base.int.range" (list (atoi $maxFails) 0) }}
    {{- $parts = append $parts (printf "max_fails=%s" $maxFails) }}
  {{- end }}
  {{- $failTimeout := include "base.string.normalize" (include "base.get" (list $rootCtx "failTimeout")) | trim }}
  {{- if $failTimeout }}
    {{- $failTimeout = include "base.string.verify" (list $failTimeout $const.NGINX.TIME) }}
    {{- $parts = append $parts (printf "fail_timeout=%s" $failTimeout) }}
  {{- end }}
  {{- $backup := include "base.scalar.bool" (include "base.get" (list $rootCtx "backup") | trim) }}
  {{- if eq $backup "true" }}
    {{- $parts = append $parts "backup" }}
  {{- end }}
  {{- $down := include "base.scalar.bool" (include "base.get" (list $rootCtx "down") | trim) }}
  {{- if eq $down "true" }}
    {{- $parts = append $parts "down" }}
  {{- end }}
  {{- printf "%s;" (join " " $parts) }}
{{- end }}
