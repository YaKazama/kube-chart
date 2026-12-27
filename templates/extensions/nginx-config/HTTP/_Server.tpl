{{- /*
  渲染 HTTP server 块及 redirectToHttps 生成的 301 server 块。

  行为: listen 必填；serverName 支持 string 或 string 数组；支持 charset、root、clientMaxBodySize、ssl、errorPages、headers、allow/deny、return、limitReq/limitConn、日志覆盖、proxyDefaults、locations、custom。
  边界: http2 按 server 级 http2 on 输出；redirectToHttps 生成独立 301 server；非法输入中断。
  入参: map，包含 listen、locations 等字段。
  返回值: 一个或多个 server 块文本。
  示例: {{- include "nginx-config.http.server" (dict "listen" (list (dict "port" 80))) }}
*/ -}}
{{- define "nginx-config.http.server" -}}
  {{- $rootCtx := . }}
  {{- if not (kindIs "map" .) }}
    {{- fail (printf "[nginx-config.http.server] context: expected map type, got '%s'" (kindOf .)) }}
  {{- end }}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $listenItems := include "base.get" (list $rootCtx "listen" (dict "required" true)) | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $listenItems) "true" }}
    {{- fail "[nginx-config.http.server] listen: must be array type" }}
  {{- end }}
  {{- if not $listenItems }}
    {{- fail "[nginx-config.http.server] listen: required non-empty array" }}
  {{- end }}

  {{- $names := "" }}
  {{- $serverNameRaw := include "base.get" (list $rootCtx "serverName") }}
  {{- if ne (trim $serverNameRaw) "" }}
    {{- $serverNameArr := $serverNameRaw | fromYamlArray }}
    {{- if ne (include "base.isFromYamlArrayError" $serverNameArr) "true" }}
      {{- $parts := list }}
      {{- range $item := $serverNameArr }}
        {{- if not (kindIs "string" $item) }}
          {{- fail "[nginx-config.http.server] serverName: items must be string type" }}
        {{- end }}
        {{- if eq (trim $item) "" }}
          {{- fail "[nginx-config.http.server] serverName: items must be non-empty" }}
        {{- end }}
        {{- $parts = append $parts (trim $item) }}
      {{- end }}
      {{- $names = join " " $parts }}
    {{- else }}
      {{- $serverName := include "base.scalar" $serverNameRaw | fromYaml }}
      {{- if ne $serverName.kind "string" }}
        {{- fail "[nginx-config.http.server] serverName: must be string or string array" }}
      {{- end }}
      {{- $names = trim $serverName.value }}
    {{- end }}
  {{- end }}

  {{- $lines := list }}
  {{- $http2 := false }}
  {{- range $item := $listenItems }}
    {{- if eq (kindOf $item) "map" }}
      {{- $flag := include "base.scalar.bool" (include "base.get" (list $item "http2") | trim) }}
      {{- if eq $flag "true" }}
        {{- $http2 = true }}
      {{- end }}
      {{- $lines = append $lines (include "nginx-config.http.listen" $item) }}
    {{- else if eq (kindOf $item) "invalid" }}
      {{- fail "[nginx-config.http.server] listen: items must be objects" }}
    {{- else }}
      {{- fail (printf "[nginx-config.http.server] listen: items must be objects, got '%s'" (kindOf $item)) }}
    {{- end }}
  {{- end }}
  {{- if $http2 }}
    {{- $lines = append $lines "http2 on;" }}
  {{- end }}
  {{- if $names }}
    {{- $lines = append $lines (printf "server_name %s;" $names) }}
  {{- end }}
  {{- $charset := include "base.string.normalize" (include "base.get" (list $rootCtx "charset")) | trim }}
  {{- if $charset }}
    {{- $lines = append $lines (printf "charset %s;" $charset) }}
  {{- end }}
  {{- $root := include "base.string.normalize" (include "base.get" (list $rootCtx "root")) | trim }}
  {{- if $root }}
    {{- $root = include "base.string.verify" (list $root $const.NGINX.TOKEN) }}
    {{- $lines = append $lines (printf "root %s;" $root) }}
  {{- end }}
  {{- $clientMaxBodySize := include "base.string.normalize" (include "base.get" (list $rootCtx "clientMaxBodySize")) | trim }}
  {{- if $clientMaxBodySize }}
    {{- $clientMaxBodySize = include "base.string.verify" (list $clientMaxBodySize $const.NGINX.SIZE) }}
    {{- $lines = append $lines (printf "client_max_body_size %s;" $clientMaxBodySize) }}
  {{- end }}
  {{- $ssl := include "base.get" (list $rootCtx "ssl") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $ssl) "true" }}
    {{- fail "[nginx-config.http.server] ssl: must be map type" }}
  {{- end }}
  {{- if $ssl }}
    {{- $rendered := include "nginx-config.definitions.serverSSL" $ssl }}
    {{- if $rendered }}
      {{- $lines = append $lines $rendered }}
    {{- end }}
  {{- end }}
  {{- $errorPages := include "base.get" (list $rootCtx "errorPages") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $errorPages) "true" }}
    {{- fail "[nginx-config.http.server] errorPages: must be array type" }}
  {{- end }}
  {{- range $item := $errorPages }}
    {{- if ne (kindOf $item) "map" }}
      {{- fail "[nginx-config.http.server] errorPages: items must be objects" }}
    {{- end }}
    {{- $rendered := include "nginx-config.definitions.errorPage" $item }}
    {{- if $rendered }}
      {{- $lines = append $lines $rendered }}
    {{- end }}
  {{- end }}
  {{- $headers := include "base.get" (list $rootCtx "headers") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $headers) "true" }}
    {{- fail "[nginx-config.http.server] headers: must be map type" }}
  {{- end }}
  {{- if $headers }}
    {{- $rendered := include "nginx-config.definitions.headers" $headers }}
    {{- if $rendered }}
      {{- $lines = append $lines $rendered }}
    {{- end }}
  {{- end }}
  {{- $allow := include "base.get" (list $rootCtx "allow") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $allow) "true" }}
    {{- fail "[nginx-config.http.server] allow: must be array type" }}
  {{- end }}
  {{- $deny := include "base.get" (list $rootCtx "deny") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $deny) "true" }}
    {{- fail "[nginx-config.http.server] deny: must be array type" }}
  {{- end }}
  {{- if or $allow $deny }}
    {{- $rendered := include "nginx-config.definitions.allowDeny" (dict "allow" $allow "deny" $deny) }}
    {{- if $rendered }}
      {{- $lines = append $lines $rendered }}
    {{- end }}
  {{- end }}
  {{- $ret := include "base.string.normalize" (include "base.get" (list $rootCtx "return")) | trim }}
  {{- if $ret }}
    {{- $lines = append $lines (printf "return %s;" $ret) }}
  {{- end }}
  {{- $limitReq := include "base.get" (list $rootCtx "limitReq") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $limitReq) "true" }}
    {{- fail "[nginx-config.http.server] limitReq: must be map type" }}
  {{- end }}
  {{- if $limitReq }}
    {{- $lines = append $lines (include "nginx-config.definitions.limitReq" $limitReq) }}
  {{- end }}
  {{- $limitConn := include "base.get" (list $rootCtx "limitConn") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $limitConn) "true" }}
    {{- fail "[nginx-config.http.server] limitConn: must be map type" }}
  {{- end }}
  {{- if $limitConn }}
    {{- $lines = append $lines (include "nginx-config.definitions.limitConn" $limitConn) }}
  {{- end }}
  {{- $accessLog := include "base.get" (list $rootCtx "accessLog") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $accessLog) "true" }}
    {{- fail "[nginx-config.http.server] accessLog: must be map type" }}
  {{- end }}
  {{- if $accessLog }}
    {{- $lines = append $lines (include "nginx-config.definitions.accessLog" $accessLog) }}
  {{- end }}
  {{- $errorLog := include "base.get" (list $rootCtx "errorLog") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $errorLog) "true" }}
    {{- fail "[nginx-config.http.server] errorLog: must be map type" }}
  {{- end }}
  {{- if $errorLog }}
    {{- $lines = append $lines (include "nginx-config.definitions.errorLog" $errorLog) }}
  {{- end }}
  {{- $proxyDefaults := include "base.get" (list $rootCtx "proxyDefaults") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $proxyDefaults) "true" }}
    {{- fail "[nginx-config.http.server] proxyDefaults: must be map type" }}
  {{- end }}
  {{- $locations := include "base.get" (list $rootCtx "locations") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $locations) "true" }}
    {{- fail "[nginx-config.http.server] locations: must be array type" }}
  {{- end }}
  {{- range $item := $locations }}
    {{- if ne (kindOf $item) "map" }}
      {{- fail "[nginx-config.http.server] locations: items must be objects" }}
    {{- end }}
    {{- $locCtx := mustDeepCopy $item }}
    {{- if $headers }}
      {{- $_ := set $locCtx "_serverHeaders" $headers }}
    {{- end }}
    {{- if $proxyDefaults }}
      {{- $_ := set $locCtx "_proxyDefaults" $proxyDefaults }}
    {{- end }}
    {{- $rendered := include "nginx-config.http.location" $locCtx }}
    {{- if $rendered }}
      {{- $lines = append $lines (indent 4 $rendered) }}
    {{- end }}
  {{- end }}
  {{- $custom := include "base.get" (list $rootCtx "custom") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $custom) "true" }}
    {{- fail "[nginx-config.http.server] custom: must be array type" }}
  {{- end }}
  {{- range $item := $custom }}
    {{- if not (kindIs "string" $item) }}
      {{- fail "[nginx-config.http.server] custom: items must be string type" }}
    {{- end }}
    {{- if ne (trim $item) "" }}
      {{- $lines = append $lines (trim $item) }}
    {{- end }}
  {{- end }}

  {{- $mainBlock := list "server {" }}
  {{- range $line := $lines }}
    {{- $mainBlock = append $mainBlock (indent 4 $line) }}
  {{- end }}
  {{- $mainBlock = append $mainBlock "}" }}
  {{- $blocks := list (join "\n" $mainBlock) }}

  {{- range $item := $listenItems }}
    {{- if eq (kindOf $item) "map" }}
      {{- $redirect := include "base.scalar.bool" (include "base.get" (list $item "redirectToHttps") | trim) }}
      {{- if eq $redirect "true" }}
        {{- $rlines := list (include "nginx-config.http.listen" $item) }}
        {{- if $names }}
          {{- $rlines = append $rlines (printf "server_name %s;" $names) }}
        {{- end }}
        {{- $rlines = append $rlines "return 301 https://$host$request_uri;" }}
        {{- $block := list "server {" }}
        {{- range $line := $rlines }}
          {{- $block = append $block (indent 4 $line) }}
        {{- end }}
        {{- $block = append $block "}" }}
        {{- $blocks = append $blocks (join "\n" $block) }}
      {{- end }}
    {{- end }}
  {{- end }}
  {{- join "\n\n" $blocks }}
{{- end }}
