{{- /*
  渲染 gzip 指令集合。

  行为: 块存在即输出 gzip on；minLength 非负整数；compLevel 1-9；proxied 为合法 token 组合；types 非空字符串。
  边界: 只输出 gzip 指令；非法输入中断。
  入参: map，包含可选 minLength、compLevel、vary、proxied、types。
  返回值: 若干行 nginx 指令。
  示例: {{- include "nginx-config.http.gzip" (dict "compLevel" 5 "proxied" "any") }}
*/ -}}
{{- define "nginx-config.http.gzip" -}}
  {{- $rootCtx := . }}
  {{- if not (kindIs "map" .) }}
    {{- fail (printf "[nginx-config.http.gzip] context: expected map type, got '%s'" (kindOf .)) }}
  {{- end }}
  {{- $lines := list "gzip on;" }}
  {{- $minLength := include "base.scalar.int" (include "base.get" (list $rootCtx "minLength")) }}
  {{- if ne $minLength "" }}
    {{- $_ := include "base.int.range" (list (atoi $minLength) 0) }}
    {{- $lines = append $lines (printf "gzip_min_length %s;" $minLength) }}
  {{- end }}
  {{- $compLevel := include "base.scalar.int" (include "base.get" (list $rootCtx "compLevel")) }}
  {{- if ne $compLevel "" }}
    {{- $_ := include "base.int.range" (list (atoi $compLevel) 1 9) }}
    {{- $lines = append $lines (printf "gzip_comp_level %s;" $compLevel) }}
  {{- end }}
  {{- $vary := include "base.scalar.bool" (include "base.get" (list $rootCtx "vary") | trim) }}
  {{- if ne $vary "" }}
    {{- $lines = append $lines (printf "gzip_vary %s;" (ternary "on" "off" (eq $vary "true"))) }}
  {{- end }}
  {{- $proxied := include "base.string.normalize" (include "base.get" (list $rootCtx "proxied")) | trim }}
  {{- if $proxied }}
    {{- $out := list }}
    {{- range $token := splitList " " $proxied }}
      {{- $v := include "base.string.enum" (list $token (list "off" "expired" "no-cache" "no-store" "private" "no_last_modified" "no_etag" "auth" "any")) }}
      {{- $out = append $out $v }}
    {{- end }}
    {{- $lines = append $lines (printf "gzip_proxied %s;" (join " " $out)) }}
  {{- end }}
  {{- $types := include "base.string.normalize" (include "base.get" (list $rootCtx "types")) | trim }}
  {{- if $types }}
    {{- $lines = append $lines (printf "gzip_types %s;" $types) }}
  {{- end }}
  {{- join "\n" $lines }}
{{- end }}
