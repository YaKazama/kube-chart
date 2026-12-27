{{- /*
  渲染 open_file_cache 系列指令。

  行为: max 必填非负整数；inactive、valid 时间；minUses 正整数；errors 布尔。
  边界: 只输出缓存指令；非法输入中断。
  入参: map，包含必填 max，可选 inactive、valid、minUses、errors。
  返回值: 若干行 nginx 指令。
  示例: {{- include "nginx-config.http.openFileCache" (dict "max" 10000 "inactive" "20s" "valid" "60s" "minUses" 2 "errors" true) }}
*/ -}}
{{- define "nginx-config.http.openFileCache" -}}
  {{- $rootCtx := . }}
  {{- if not (kindIs "map" .) }}
    {{- fail (printf "[nginx-config.http.openFileCache] context: expected map type, got '%s'" (kindOf .)) }}
  {{- end }}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $max := include "base.scalar.int" (include "base.get" (list $rootCtx "max" (dict "required" true))) }}
  {{- if eq $max "" }}
    {{- fail "[nginx-config.http.openFileCache] max: required integer" }}
  {{- end }}
  {{- $_ := include "base.int.range" (list (atoi $max) 0) }}
  {{- $inactive := include "base.string.normalize" (include "base.get" (list $rootCtx "inactive")) | trim }}
  {{- if $inactive }}
    {{- $inactive = include "base.string.verify" (list $inactive $const.NGINX.TIME) }}
  {{- end }}
  {{- $lines := list }}
  {{- if $inactive }}
    {{- $lines = append $lines (printf "open_file_cache max=%s inactive=%s;" $max $inactive) }}
  {{- else }}
    {{- $lines = append $lines (printf "open_file_cache max=%s;" $max) }}
  {{- end }}
  {{- $valid := include "base.string.normalize" (include "base.get" (list $rootCtx "valid")) | trim }}
  {{- if $valid }}
    {{- $valid = include "base.string.verify" (list $valid $const.NGINX.TIME) }}
    {{- $lines = append $lines (printf "open_file_cache_valid %s;" $valid) }}
  {{- end }}
  {{- $minUses := include "base.scalar.int" (include "base.get" (list $rootCtx "minUses")) }}
  {{- if ne $minUses "" }}
    {{- $_ := include "base.int.range" (list (atoi $minUses) 1) }}
    {{- $lines = append $lines (printf "open_file_cache_min_uses %s;" $minUses) }}
  {{- end }}
  {{- $errors := include "base.scalar.bool" (include "base.get" (list $rootCtx "errors") | trim) }}
  {{- if ne $errors "" }}
    {{- $lines = append $lines (printf "open_file_cache_errors %s;" (ternary "on" "off" (eq $errors "true"))) }}
  {{- end }}
  {{- join "\n" $lines }}
{{- end }}
