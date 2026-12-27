{{- /*
  渲染 stream server 块。

  行为: listen、proxyPass 必填；支持 proxyTimeout、proxyResponses、proxyProtocol、sslPreread、tcpNodelay、ssl、allow/deny、limitConn、custom。
  边界: 仅输出 server 块；非法输入中断。
  入参: map，包含 listen、proxyPass 及其他可选字段。
  返回值: server 块文本。
  示例: {{- include "nginx-config.stream.server" (dict "listen" (list (dict "port" 3306)) "proxyPass" "mysql_backend") }}
*/ -}}
{{- define "nginx-config.stream.server" -}}
  {{- $rootCtx := . }}
  {{- if not (kindIs "map" .) }}
    {{- fail (printf "[nginx-config.stream.server] context: expected map type, got '%s'" (kindOf .)) }}
  {{- end }}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $listenItems := include "base.get" (list $rootCtx "listen" (dict "required" true)) | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $listenItems) "true" }}
    {{- fail "[nginx-config.stream.server] listen: must be array type" }}
  {{- end }}
  {{- if not $listenItems }}
    {{- fail "[nginx-config.stream.server] listen: required non-empty array" }}
  {{- end }}
  {{- $lines := list }}
  {{- range $item := $listenItems }}
    {{- if ne (kindOf $item) "map" }}
      {{- fail "[nginx-config.stream.server] listen: items must be objects" }}
    {{- end }}
    {{- $lines = append $lines (include "nginx-config.stream.listen" $item) }}
  {{- end }}
  {{- $proxyPass := include "base.string.normalize" (include "base.get" (list $rootCtx "proxyPass" (dict "required" true))) | trim }}
  {{- if eq $proxyPass "" }}
    {{- fail "[nginx-config.stream.server] proxyPass: required non-empty string" }}
  {{- end }}
  {{- $lines = append $lines (printf "proxy_pass %s;" $proxyPass) }}
  {{- $proxyTimeout := include "base.string.normalize" (include "base.get" (list $rootCtx "proxyTimeout")) | trim }}
  {{- if $proxyTimeout }}
    {{- $proxyTimeout = include "base.string.verify" (list $proxyTimeout $const.NGINX.TIME) }}
    {{- $lines = append $lines (printf "proxy_timeout %s;" $proxyTimeout) }}
  {{- end }}
  {{- $proxyResponses := include "base.scalar.int" (include "base.get" (list $rootCtx "proxyResponses")) }}
  {{- if ne $proxyResponses "" }}
    {{- $_ := include "base.int.range" (list (atoi $proxyResponses) 0) }}
    {{- $lines = append $lines (printf "proxy_responses %s;" $proxyResponses) }}
  {{- end }}
  {{- range $item := list (list "proxyProtocol" "proxy_protocol") (list "sslPreread" "ssl_preread") (list "tcpNodelay" "tcp_nodelay") }}
    {{- $key := index $item 0 }}
    {{- $directive := index $item 1 }}
    {{- $b := include "base.scalar.bool" (include "base.get" (list $rootCtx $key) | trim) }}
    {{- if ne $b "" }}
      {{- $lines = append $lines (printf "%s %s;" $directive (ternary "on" "off" (eq $b "true"))) }}
    {{- end }}
  {{- end }}
  {{- $ssl := include "base.get" (list $rootCtx "ssl") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $ssl) "true" }}
    {{- fail "[nginx-config.stream.server] ssl: must be map type" }}
  {{- end }}
  {{- if $ssl }}
    {{- $lines = append $lines (include "nginx-config.definitions.serverSSL" $ssl) }}
  {{- end }}
  {{- $allow := include "base.get" (list $rootCtx "allow") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $allow) "true" }}
    {{- fail "[nginx-config.stream.server] allow: must be array type" }}
  {{- end }}
  {{- $deny := include "base.get" (list $rootCtx "deny") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $deny) "true" }}
    {{- fail "[nginx-config.stream.server] deny: must be array type" }}
  {{- end }}
  {{- if or $allow $deny }}
    {{- $rendered := include "nginx-config.definitions.allowDeny" (dict "allow" $allow "deny" $deny) }}
    {{- if $rendered }}
      {{- $lines = append $lines $rendered }}
    {{- end }}
  {{- end }}
  {{- $limitConn := include "base.get" (list $rootCtx "limitConn") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $limitConn) "true" }}
    {{- fail "[nginx-config.stream.server] limitConn: must be map type" }}
  {{- end }}
  {{- if $limitConn }}
    {{- $lines = append $lines (include "nginx-config.definitions.limitConn" $limitConn) }}
  {{- end }}
  {{- $custom := include "base.get" (list $rootCtx "custom") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $custom) "true" }}
    {{- fail "[nginx-config.stream.server] custom: must be array type" }}
  {{- end }}
  {{- range $item := $custom }}
    {{- if not (kindIs "string" $item) }}
      {{- fail "[nginx-config.stream.server] custom: items must be string type" }}
    {{- end }}
    {{- if ne (trim $item) "" }}
      {{- $lines = append $lines (trim $item) }}
    {{- end }}
  {{- end }}
  {{- $block := list "server {" }}
  {{- range $line := $lines }}
    {{- $block = append $block (indent 4 $line) }}
  {{- end }}
  {{- $block = append $block "}" }}
  {{- join "\n" $block }}
{{- end }}
