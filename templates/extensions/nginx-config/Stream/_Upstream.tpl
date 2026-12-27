{{- /*
  渲染 stream upstream 块。

  行为: name、servers 必填；strategy 可选枚举 least_conn/random/hash；hash 策略要求 hashKey；hashConsistent 可选；custom 可选。
  边界: 只输出 upstream 块；非法输入中断。
  入参: map，包含 name、servers，可选 strategy、hashKey、hashConsistent。
  返回值: upstream 块文本。
  示例: {{- include "nginx-config.stream.upstream" (dict "name" "mysql_backend" "servers" (list (dict "address" "mysql:3306"))) }}
*/ -}}
{{- define "nginx-config.stream.upstream" -}}
  {{- $rootCtx := . }}
  {{- if not (kindIs "map" .) }}
    {{- fail (printf "[nginx-config.stream.upstream] context: expected map type, got '%s'" (kindOf .)) }}
  {{- end }}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $name := include "base.string.normalize" (include "base.get" (list $rootCtx "name" (dict "required" true))) | trim }}
  {{- $_ := include "base.string.verify" (list $name $const.NGINX.NAME) }}
  {{- $lines := list }}
  {{- $strategy := include "base.string.normalize" (include "base.get" (list $rootCtx "strategy")) | trim }}
  {{- if $strategy }}
    {{- $strategy = include "base.string.enum" (list $strategy (list "least_conn" "random" "hash")) }}
    {{- if eq $strategy "hash" }}
      {{- $hashKey := include "base.string.normalize" (include "base.get" (list $rootCtx "hashKey" (dict "required" true))) | trim }}
      {{- if eq $hashKey "" }}
        {{- fail "[nginx-config.stream.upstream] hashKey: required when strategy is hash" }}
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
  {{- $servers := include "base.get" (list $rootCtx "servers" (dict "required" true)) | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $servers) "true" }}
    {{- fail "[nginx-config.stream.upstream] servers: must be array type" }}
  {{- end }}
  {{- if not $servers }}
    {{- fail "[nginx-config.stream.upstream] servers: required non-empty array" }}
  {{- end }}
  {{- range $server := $servers }}
    {{- if ne (kindOf $server) "map" }}
      {{- fail "[nginx-config.stream.upstream] servers: items must be objects" }}
    {{- end }}
    {{- $rendered := include "nginx-config.definitions.upstreamServer" $server }}
    {{- if $rendered }}
      {{- $lines = append $lines (indent 4 $rendered) }}
    {{- end }}
  {{- end }}
  {{- $custom := include "base.get" (list $rootCtx "custom") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $custom) "true" }}
    {{- fail "[nginx-config.stream.upstream] custom: must be array type" }}
  {{- end }}
  {{- range $item := $custom }}
    {{- if not (kindIs "string" $item) }}
      {{- fail "[nginx-config.stream.upstream] custom: items must be string type" }}
    {{- end }}
    {{- if ne (trim $item) "" }}
      {{- $lines = append $lines (printf "    %s" (trim $item)) }}
    {{- end }}
  {{- end }}
  {{- $all := prepend $lines (printf "upstream %s {" $name) }}
  {{- $all = append $all "}" }}
  {{- join "\n" $all }}
{{- end }}
