{{- /*
  渲染 HTTP location 块。

  行为: path 必填，modifier 可选枚举；支持 root/alias/index/tryFiles/expires/return/internal、rewrite、authBasic、authRequest、proxyCache、proxyPass/grpcPass、proxy、headers、allow/deny、limitReq/limitConn、stubStatus、custom。
  边界: proxyPass 与 grpcPass 互斥；headers 与 server 传入的非 location 头合并后输出；非法输入中断。
  入参: map，包含必填 path，可选字段及内部 _serverHeaders、_proxyDefaults。
  返回值: location 块文本。
  示例: {{- include "nginx-config.http.location" (dict "path" "/api" "proxyPass" "http://backend") }}
*/ -}}
{{- define "nginx-config.http.location" -}}
  {{- $rootCtx := . }}
  {{- if not (kindIs "map" .) }}
    {{- fail (printf "[nginx-config.http.location] context: expected map type, got '%s'" (kindOf .)) }}
  {{- end }}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $modifier := include "base.string.normalize" (include "base.get" (list $rootCtx "modifier")) | trim }}
  {{- if $modifier }}
    {{- $modifier = include "base.string.enum" (list $modifier (list "=" "~" "~*" "^~")) }}
  {{- end }}
  {{- $path := include "base.string.normalize" (include "base.get" (list $rootCtx "path" (dict "required" true))) | trim }}
  {{- if eq $path "" }}
    {{- fail "[nginx-config.http.location] path: required non-empty string" }}
  {{- end }}
  {{- $lines := list }}

  {{- $root := include "base.string.normalize" (include "base.get" (list $rootCtx "root")) | trim }}
  {{- if $root }}
    {{- $root = include "base.string.verify" (list $root $const.NGINX.TOKEN) }}
    {{- $lines = append $lines (printf "root %s;" $root) }}
  {{- end }}
  {{- $alias := include "base.string.normalize" (include "base.get" (list $rootCtx "alias")) | trim }}
  {{- if $alias }}
    {{- $alias = include "base.string.verify" (list $alias $const.NGINX.TOKEN) }}
    {{- $lines = append $lines (printf "alias %s;" $alias) }}
  {{- end }}
  {{- $index := include "base.string.normalize" (include "base.get" (list $rootCtx "index")) | trim }}
  {{- if $index }}
    {{- $lines = append $lines (printf "index %s;" $index) }}
  {{- end }}
  {{- $tryFiles := include "base.string.normalize" (include "base.get" (list $rootCtx "tryFiles")) | trim }}
  {{- if $tryFiles }}
    {{- $lines = append $lines (printf "try_files %s;" $tryFiles) }}
  {{- end }}
  {{- $expires := include "base.string.normalize" (include "base.get" (list $rootCtx "expires")) | trim }}
  {{- if $expires }}
    {{- if not (or (has $expires (list "max" "off" "epoch")) (hasPrefix "@" $expires)) }}
      {{- $expires = include "base.string.verify" (list $expires $const.NGINX.TIME) }}
    {{- end }}
    {{- $lines = append $lines (printf "expires %s;" $expires) }}
  {{- end }}
  {{- $ret := include "base.string.normalize" (include "base.get" (list $rootCtx "return")) | trim }}
  {{- if $ret }}
    {{- $lines = append $lines (printf "return %s;" $ret) }}
  {{- end }}
  {{- $internal := include "base.scalar.bool" (include "base.get" (list $rootCtx "internal") | trim) }}
  {{- if ne $internal "" }}
    {{- if eq $internal "true" }}
      {{- $lines = append $lines "internal;" }}
    {{- end }}
  {{- end }}
  {{- $rewrites := include "base.get" (list $rootCtx "rewrite") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $rewrites) "true" }}
    {{- fail "[nginx-config.http.location] rewrite: must be array type" }}
  {{- end }}
  {{- if $rewrites }}
    {{- $rendered := include "nginx-config.definitions.rewrite" $rewrites }}
    {{- if $rendered }}
      {{- $lines = append $lines $rendered }}
    {{- end }}
  {{- end }}
  {{- $authBasic := include "base.get" (list $rootCtx "authBasic") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $authBasic) "true" }}
    {{- fail "[nginx-config.http.location] authBasic: must be map type" }}
  {{- end }}
  {{- if $authBasic }}
    {{- $lines = append $lines (include "nginx-config.definitions.authBasic" $authBasic) }}
  {{- end }}
  {{- $authRequest := include "base.get" (list $rootCtx "authRequest") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $authRequest) "true" }}
    {{- fail "[nginx-config.http.location] authRequest: must be map type" }}
  {{- end }}
  {{- if $authRequest }}
    {{- $lines = append $lines (include "nginx-config.definitions.authRequest" $authRequest) }}
  {{- end }}
  {{- $proxyCache := include "base.get" (list $rootCtx "proxyCache") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $proxyCache) "true" }}
    {{- fail "[nginx-config.http.location] proxyCache: must be map type" }}
  {{- end }}
  {{- if $proxyCache }}
    {{- $lines = append $lines (include "nginx-config.definitions.proxyCache" $proxyCache) }}
  {{- end }}
  {{- $proxyPass := include "base.string.normalize" (include "base.get" (list $rootCtx "proxyPass")) | trim }}
  {{- $grpcPass := include "base.string.normalize" (include "base.get" (list $rootCtx "grpcPass")) | trim }}
  {{- if and $proxyPass $grpcPass }}
    {{- fail "[nginx-config.http.location] proxyPass/grpcPass: cannot both be set" }}
  {{- end }}
  {{- if $proxyPass }}
    {{- $lines = append $lines (printf "proxy_pass %s;" $proxyPass) }}
  {{- end }}
  {{- if $grpcPass }}
    {{- $lines = append $lines (printf "grpc_pass %s;" $grpcPass) }}
  {{- end }}
  {{- $proxyDefaults := dict }}
  {{- if hasKey . "_proxyDefaults" }}
    {{- if eq (kindOf ._proxyDefaults) "map" }}
      {{- $proxyDefaults = ._proxyDefaults }}
    {{- else if ._proxyDefaults }}
      {{- fail "[nginx-config.http.location] _proxyDefaults: must be map type" }}
    {{- end }}
  {{- end }}
  {{- $proxy := include "base.get" (list $rootCtx "proxy") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $proxy) "true" }}
    {{- fail "[nginx-config.http.location] proxy: must be map type" }}
  {{- end }}
  {{- if or $proxyDefaults $proxy }}
    {{- $rendered := include "nginx-config.definitions.proxy" (dict "defaults" $proxyDefaults "override" $proxy) }}
    {{- if $rendered }}
      {{- $lines = append $lines $rendered }}
    {{- end }}
  {{- end }}
  {{- $serverHeaders := dict }}
  {{- if hasKey . "_serverHeaders" }}
    {{- if eq (kindOf ._serverHeaders) "map" }}
      {{- $serverHeaders = ._serverHeaders }}
    {{- else if ._serverHeaders }}
      {{- fail "[nginx-config.http.location] _serverHeaders: must be map type" }}
    {{- end }}
  {{- end }}
  {{- $locHeaders := include "base.get" (list $rootCtx "headers") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $locHeaders) "true" }}
    {{- fail "[nginx-config.http.location] headers: must be map type" }}
  {{- end }}
  {{- $headers := mustMergeOverwrite (dict) (mustDeepCopy $serverHeaders) }}
  {{- $_ := mustMergeOverwrite $headers (mustDeepCopy $locHeaders) }}
  {{- if $headers }}
    {{- $rendered := include "nginx-config.definitions.headers" $headers }}
    {{- if $rendered }}
      {{- $lines = append $lines $rendered }}
    {{- end }}
  {{- end }}
  {{- $allow := include "base.get" (list $rootCtx "allow") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $allow) "true" }}
    {{- fail "[nginx-config.http.location] allow: must be array type" }}
  {{- end }}
  {{- $deny := include "base.get" (list $rootCtx "deny") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $deny) "true" }}
    {{- fail "[nginx-config.http.location] deny: must be array type" }}
  {{- end }}
  {{- if or $allow $deny }}
    {{- $rendered := include "nginx-config.definitions.allowDeny" (dict "allow" $allow "deny" $deny) }}
    {{- if $rendered }}
      {{- $lines = append $lines $rendered }}
    {{- end }}
  {{- end }}
  {{- $limitReq := include "base.get" (list $rootCtx "limitReq") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $limitReq) "true" }}
    {{- fail "[nginx-config.http.location] limitReq: must be map type" }}
  {{- end }}
  {{- if $limitReq }}
    {{- $lines = append $lines (include "nginx-config.definitions.limitReq" $limitReq) }}
  {{- end }}
  {{- $limitConn := include "base.get" (list $rootCtx "limitConn") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $limitConn) "true" }}
    {{- fail "[nginx-config.http.location] limitConn: must be map type" }}
  {{- end }}
  {{- if $limitConn }}
    {{- $lines = append $lines (include "nginx-config.definitions.limitConn" $limitConn) }}
  {{- end }}
  {{- $stubStatus := include "base.scalar.bool" (include "base.get" (list $rootCtx "stubStatus") | trim) }}
  {{- if eq $stubStatus "true" }}
    {{- $lines = append $lines "stub_status;" }}
  {{- end }}
  {{- $custom := include "base.get" (list $rootCtx "custom") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $custom) "true" }}
    {{- fail "[nginx-config.http.location] custom: must be array type" }}
  {{- end }}
  {{- range $item := $custom }}
    {{- if not (kindIs "string" $item) }}
      {{- fail "[nginx-config.http.location] custom: items must be string type" }}
    {{- end }}
    {{- if ne (trim $item) "" }}
      {{- $lines = append $lines (trim $item) }}
    {{- end }}
  {{- end }}

  {{- $parts := list "location" }}
  {{- if $modifier }}
    {{- $parts = append $parts $modifier }}
  {{- end }}
  {{- $parts = append $parts $path }}
  {{- $all := list (printf "%s {" (join " " $parts)) }}
  {{- range $line := $lines }}
    {{- $all = append $all (indent 4 $line) }}
  {{- end }}
  {{- $all = append $all "}" }}
  {{- join "\n" $all }}
{{- end }}
