{{- /*
  渲染 location 级 proxy_cache 指令集合。

  行为: zone 必填标识符；valid 可选字符串数组；key、bypass、noCache 可选字符串。
  边界: 只输出 proxy_cache 相关指令；非法输入中断。
  入参: map，包含必填 zone，可选 valid、key、bypass、noCache。
  返回值: 若干行 nginx 指令。
  示例: {{- include "nginx-config.definitions.proxyCache" (dict "zone" "static_cache" "valid" (list "200 302 10m")) }}
*/ -}}
{{- define "nginx-config.definitions.proxyCache" -}}
  {{- $rootCtx := . }}
  {{- if not (kindIs "map" .) }}
    {{- fail (printf "[nginx-config.definitions.proxyCache] context: expected map type, got '%s'" (kindOf .)) }}
  {{- end }}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $zone := include "base.string.normalize" (include "base.get" (list $rootCtx "zone" (dict "required" true))) | trim }}
  {{- $_ := include "base.string.verify" (list $zone $const.NGINX.IDENT) }}
  {{- $lines := list (printf "proxy_cache %s;" $zone) }}
  {{- $valid := include "base.get" (list $rootCtx "valid") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $valid) "true" }}
    {{- fail "[nginx-config.definitions.proxyCache] valid: must be array type" }}
  {{- end }}
  {{- range $item := $valid }}
    {{- if not (kindIs "string" $item) }}
      {{- fail "[nginx-config.definitions.proxyCache] valid: items must be string type" }}
    {{- end }}
    {{- $v := trim $item }}
    {{- if eq $v "" }}
      {{- fail "[nginx-config.definitions.proxyCache] valid: items must be non-empty" }}
    {{- end }}
    {{- $lines = append $lines (printf "proxy_cache_valid %s;" $v) }}
  {{- end }}
  {{- range $field := list (list "key" "proxy_cache_key") (list "bypass" "proxy_cache_bypass") (list "noCache" "proxy_no_cache") }}
    {{- $key := index $field 0 }}
    {{- $directive := index $field 1 }}
    {{- $v := include "base.string.normalize" (include "base.get" (list $rootCtx $key)) | trim }}
    {{- if $v }}
      {{- $lines = append $lines (printf "%s %s;" $directive $v) }}
    {{- end }}
  {{- end }}
  {{- join "\n" $lines }}
{{- end }}
