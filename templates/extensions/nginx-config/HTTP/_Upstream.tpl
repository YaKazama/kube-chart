{{- /*
  渲染 HTTP upstream 块。

  行为: name、servers 必填；strategy 可选枚举；hash 策略要求 hashKey；keepalive 可选正整数；custom 可选。
  边界: 仅输出 upstream 块；非法输入中断。
  入参: map，包含 name、servers，可选 strategy、hashKey、hashConsistent、keepalive。
  返回值: upstream 块文本。
  示例: {{- include "nginx-config.http.upstream" (dict "name" "backend" "servers" (list (dict "address" "app:8080"))) }}
*/ -}}
{{- define "nginx-config.http.upstream" -}}
  {{- $rootCtx := . }}
  {{- if not (kindIs "map" .) }}
    {{- fail (printf "[nginx-config.http.upstream] context: expected map type, got '%s'" (kindOf .)) }}
  {{- end }}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $name := include "base.string.normalize" (include "base.get" (list $rootCtx "name" (dict "required" true))) | trim }}
  {{- $_ := include "base.string.verify" (list $name $const.NGINX.NAME) }}
  {{- $lines := list }}
  {{- $strategy := include "base.string.normalize" (include "base.get" (list $rootCtx "strategy")) | trim }}
  {{- if $strategy }}
    {{- $strategy = include "base.string.enum" (list $strategy (list "ip_hash" "least_conn" "random" "hash")) }}
    {{- if eq $strategy "hash" }}
      {{- $hashKey := include "base.string.normalize" (include "base.get" (list $rootCtx "hashKey" (dict "required" true))) | trim }}
      {{- if eq $hashKey "" }}
        {{- fail "[nginx-config.http.upstream] hashKey: required when strategy is hash" }}
      {{- end }}
      {{- $consistent := include "base.scalar.bool" (include "base.get" (list $rootCtx "hashConsistent") | trim) }}
      {{- if eq $consistent "true" }}
        {{- $lines = append $lines (printf "hash %s consistent;" $hashKey) }}
      {{- else }}
        {{- $lines = append $lines (printf "hash %s;" $hashKey) }}
      {{- end }}
    {{- else }}
      {{- $lines = append $lines (printf "%s;" $strategy) }}
    {{- end }}
  {{- end }}
  {{- $keepalive := include "base.scalar.int" (include "base.get" (list $rootCtx "keepalive")) }}
  {{- if ne $keepalive "" }}
    {{- $_ := include "base.int.range" (list (atoi $keepalive) 1) }}
    {{- $lines = append $lines (printf "keepalive %s;" $keepalive) }}
  {{- end }}
  {{- $servers := include "base.get" (list $rootCtx "servers" (dict "required" true)) | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $servers) "true" }}
    {{- fail "[nginx-config.http.upstream] servers: must be array type" }}
  {{- end }}
  {{- if not $servers }}
    {{- fail "[nginx-config.http.upstream] servers: required non-empty array" }}
  {{- end }}
  {{- range $server := $servers }}
    {{- $rendered := include "nginx-config.definitions.upstreamServer" $server }}
    {{- if $rendered }}
      {{- $lines = append $lines (indent 4 $rendered) }}
    {{- end }}
  {{- end }}
  {{- $custom := include "base.get" (list $rootCtx "custom") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $custom) "true" }}
    {{- fail "[nginx-config.http.upstream] custom: must be array type" }}
  {{- end }}
  {{- range $item := $custom }}
    {{- if not (kindIs "string" $item) }}
      {{- fail "[nginx-config.http.upstream] custom: items must be string type" }}
    {{- end }}
    {{- if ne (trim $item) "" }}
      {{- $lines = append $lines (printf "    %s" (trim $item)) }}
    {{- end }}
  {{- end }}
  {{- $header := printf "upstream %s {" $name }}
  {{- $all := prepend $lines $header }}
  {{- $all = append $all "}" }}
  {{- join "\n" $all }}
{{- end }}
