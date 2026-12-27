{{- /*
  渲染 proxy_cache_path 指令。

  行为: path 必填；name 可选标识；levels 可选格式；keysZone 必填 zone:size；inactive 时间；maxSize 大小；useTempPath 布尔。
  边界: 只输出一条指令；非法输入中断。
  入参: map，包含必填 path、keysZone，可选 name、levels、inactive、maxSize、useTempPath。
  返回值: 一行 nginx 指令。
  示例: {{- include "nginx-config.http.proxyCachePath" (dict "path" "/var/cache/nginx/static" "keysZone" "static_cache:10m") }}
*/ -}}
{{- define "nginx-config.http.proxyCachePath" -}}
  {{- $rootCtx := . }}
  {{- if not (kindIs "map" .) }}
    {{- fail (printf "[nginx-config.http.proxyCachePath] context: expected map type, got '%s'" (kindOf .)) }}
  {{- end }}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $path := include "base.string.normalize" (include "base.get" (list $rootCtx "path" (dict "required" true))) | trim }}
  {{- $_ := include "base.string.verify" (list $path $const.NGINX.TOKEN) }}
  {{- $name := include "base.string.normalize" (include "base.get" (list $rootCtx "name")) | trim }}
  {{- if $name }}
    {{- $_ := include "base.string.verify" (list $name $const.NGINX.NAME) }}
  {{- end }}
  {{- $lines := list }}
  {{- $levels := include "base.string.normalize" (include "base.get" (list $rootCtx "levels")) | trim }}
  {{- if $levels }}
    {{- $levels = include "base.string.verify" (list $levels $const.NGINX.LEVELS) }}
    {{- $lines = append $lines (printf "levels=%s" $levels) }}
  {{- end }}
  {{- $keysZone := include "base.string.normalize" (include "base.get" (list $rootCtx "keysZone" (dict "required" true))) | trim }}
  {{- $keysZone = include "base.string.verify" (list $keysZone $const.NGINX.ZONE) }}
  {{- $lines = append $lines (printf "keys_zone=%s" $keysZone) }}
  {{- $inactive := include "base.string.normalize" (include "base.get" (list $rootCtx "inactive")) | trim }}
  {{- if $inactive }}
    {{- $inactive = include "base.string.verify" (list $inactive $const.NGINX.TIME) }}
    {{- $lines = append $lines (printf "inactive=%s" $inactive) }}
  {{- end }}
  {{- $maxSize := include "base.string.normalize" (include "base.get" (list $rootCtx "maxSize")) | trim }}
  {{- if $maxSize }}
    {{- $maxSize = include "base.string.verify" (list $maxSize $const.NGINX.SIZE) }}
    {{- $lines = append $lines (printf "max_size=%s" $maxSize) }}
  {{- end }}
  {{- $useTempPath := include "base.scalar.bool" (include "base.get" (list $rootCtx "useTempPath") | trim) }}
  {{- if ne $useTempPath "" }}
    {{- $lines = append $lines (printf "use_temp_path=%s" (ternary "on" "off" (eq $useTempPath "true"))) }}
  {{- end }}
  {{- printf "proxy_cache_path %s %s;" $path (join " " $lines) }}
{{- end }}
