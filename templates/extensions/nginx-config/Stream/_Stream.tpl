{{- /*
  渲染 stream {} 块。

  行为: 按字段输出日志、转发默认值、resolver、限流区域、maps、upstreams、servers 与 custom。
  边界: 仅输出 stream 块；不注入 nginx 默认值；非法输入中断。
  入参: map，对应 nginx.stream 结构。
  返回值: stream 块文本。
  示例: {{- include "nginx-config.stream" (dict) }}
*/ -}}
{{- define "nginx-config.stream" -}}
  {{- $rootCtx := . }}
  {{- if not (kindIs "map" .) }}
    {{- fail (printf "[nginx-config.stream] context: expected map type, got '%s'" (kindOf .)) }}
  {{- end }}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $lines := list }}
  {{- $logFormats := include "base.get" (list $rootCtx "logFormats") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $logFormats) "true" }}
    {{- fail "[nginx-config.stream] logFormats: must be map type" }}
  {{- end }}
  {{- range $name, $format := $logFormats }}
    {{- if not (kindIs "string" $format) }}
      {{- fail (printf "[nginx-config.stream] logFormats.%v: expected string type" $name) }}
    {{- end }}
    {{- $lines = append $lines (include "nginx-config.definitions.logFormat" (dict "name" (toString $name) "format" $format)) }}
  {{- end }}
  {{- $accessLog := include "base.get" (list $rootCtx "accessLog") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $accessLog) "true" }}
    {{- fail "[nginx-config.stream] accessLog: must be map type" }}
  {{- end }}
  {{- if $accessLog }}
    {{- $lines = append $lines (include "nginx-config.definitions.accessLog" $accessLog) }}
  {{- end }}
  {{- $errorLog := include "base.get" (list $rootCtx "errorLog") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $errorLog) "true" }}
    {{- fail "[nginx-config.stream] errorLog: must be map type" }}
  {{- end }}
  {{- if $errorLog }}
    {{- $lines = append $lines (include "nginx-config.definitions.errorLog" $errorLog) }}
  {{- end }}
  {{- range $item := list (list "proxyConnectTimeout" "proxy_connect_timeout") (list "proxyTimeout" "proxy_timeout") }}
    {{- $key := index $item 0 }}
    {{- $directive := index $item 1 }}
    {{- $v := include "base.string.normalize" (include "base.get" (list $rootCtx $key)) | trim }}
    {{- if $v }}
      {{- $v = include "base.string.verify" (list $v $const.NGINX.TIME) }}
      {{- $lines = append $lines (printf "%s %s;" $directive $v) }}
    {{- end }}
  {{- end }}
  {{- range $item := list (list "proxyProtocol" "proxy_protocol") (list "tcpNodelay" "tcp_nodelay") }}
    {{- $key := index $item 0 }}
    {{- $directive := index $item 1 }}
    {{- $b := include "base.scalar.bool" (include "base.get" (list $rootCtx $key) | trim) }}
    {{- if ne $b "" }}
      {{- $lines = append $lines (printf "%s %s;" $directive (ternary "on" "off" (eq $b "true"))) }}
    {{- end }}
  {{- end }}
  {{- $resolver := include "base.string.normalize" (include "base.get" (list $rootCtx "resolver")) | trim }}
  {{- if $resolver }}
    {{- $lines = append $lines (printf "resolver %s;" $resolver) }}
  {{- end }}
  {{- $resolverTimeout := include "base.string.normalize" (include "base.get" (list $rootCtx "resolverTimeout")) | trim }}
  {{- if $resolverTimeout }}
    {{- $resolverTimeout = include "base.string.verify" (list $resolverTimeout $const.NGINX.TIME) }}
    {{- $lines = append $lines (printf "resolver_timeout %s;" $resolverTimeout) }}
  {{- end }}
  {{- $limitConnZones := include "base.get" (list $rootCtx "limitConnZones") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $limitConnZones) "true" }}
    {{- fail "[nginx-config.stream] limitConnZones: must be array type" }}
  {{- end }}
  {{- range $item := $limitConnZones }}
    {{- if ne (kindOf $item) "map" }}
      {{- fail "[nginx-config.stream] limitConnZones: items must be objects" }}
    {{- end }}
    {{- $lines = append $lines (include "nginx-config.definitions.limitConnZone" $item) }}
  {{- end }}
  {{- $maps := include "base.get" (list $rootCtx "maps") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $maps) "true" }}
    {{- fail "[nginx-config.stream] maps: must be array type" }}
  {{- end }}
  {{- range $item := $maps }}
    {{- if ne (kindOf $item) "map" }}
      {{- fail "[nginx-config.stream] maps: items must be objects" }}
    {{- end }}
    {{- $lines = append $lines (include "nginx-config.definitions.map" $item) }}
  {{- end }}
  {{- $upstreams := include "base.get" (list $rootCtx "upstreams") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $upstreams) "true" }}
    {{- fail "[nginx-config.stream] upstreams: must be array type" }}
  {{- end }}
  {{- range $item := $upstreams }}
    {{- if ne (kindOf $item) "map" }}
      {{- fail "[nginx-config.stream] upstreams: items must be objects" }}
    {{- end }}
    {{- $lines = append $lines (include "nginx-config.stream.upstream" $item) }}
  {{- end }}
  {{- $servers := include "base.get" (list $rootCtx "servers") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $servers) "true" }}
    {{- fail "[nginx-config.stream] servers: must be array type" }}
  {{- end }}
  {{- range $item := $servers }}
    {{- if ne (kindOf $item) "map" }}
      {{- fail "[nginx-config.stream] servers: items must be objects" }}
    {{- end }}
    {{- $lines = append $lines (include "nginx-config.stream.server" $item) }}
  {{- end }}
  {{- $custom := include "base.get" (list $rootCtx "custom") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $custom) "true" }}
    {{- fail "[nginx-config.stream] custom: must be array type" }}
  {{- end }}
  {{- range $item := $custom }}
    {{- if not (kindIs "string" $item) }}
      {{- fail "[nginx-config.stream] custom: items must be string type" }}
    {{- end }}
    {{- if ne (trim $item) "" }}
      {{- $lines = append $lines (trim $item) }}
    {{- end }}
  {{- end }}
  {{- $block := list "stream {" }}
  {{- range $line := $lines }}
    {{- $block = append $block (indent 4 $line) }}
  {{- end }}
  {{- $block = append $block "}" }}
  {{- join "\n" $block }}
{{- end }}
