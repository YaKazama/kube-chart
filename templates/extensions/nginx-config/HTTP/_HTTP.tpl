{{- /*
  渲染 http {} 块。

  行为: 按字段输出日志、请求处理、临时目录、realIp、openFileCache、gzip、限流、SSL、resolver、maps、缓存路径、upstream、server 与 custom。
  边界: 仅输出 http 块；不注入 nginx 默认值；非法输入中断。
  入参: map，对应 nginx.http 结构。
  返回值: http 块文本。
  示例: {{- include "nginx-config.http" (dict) }}
*/ -}}
{{- define "nginx-config.http" -}}
  {{- $rootCtx := . }}
  {{- if not (kindIs "map" .) }}
    {{- fail (printf "[nginx-config.http] context: expected map type, got '%s'" (kindOf .)) }}
  {{- end }}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $lines := list }}

  {{- $logFormats := include "base.get" (list $rootCtx "logFormats") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $logFormats) "true" }}
    {{- fail "[nginx-config.http] logFormats: must be map type" }}
  {{- end }}
  {{- range $name, $format := $logFormats }}
    {{- if not (kindIs "string" $format) }}
      {{- fail (printf "[nginx-config.http] logFormats.%v: expected string type" $name) }}
    {{- end }}
    {{- $lines = append $lines (include "nginx-config.definitions.logFormat" (dict "name" (toString $name) "format" $format)) }}
  {{- end }}
  {{- $accessLog := include "base.get" (list $rootCtx "accessLog") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $accessLog) "true" }}
    {{- fail "[nginx-config.http] accessLog: must be map type" }}
  {{- end }}
  {{- if $accessLog }}
    {{- $lines = append $lines (include "nginx-config.definitions.accessLog" $accessLog) }}
  {{- end }}
  {{- $errorLog := include "base.get" (list $rootCtx "errorLog") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $errorLog) "true" }}
    {{- fail "[nginx-config.http] errorLog: must be map type" }}
  {{- end }}
  {{- if $errorLog }}
    {{- $lines = append $lines (include "nginx-config.definitions.errorLog" $errorLog) }}
  {{- end }}

  {{- $includes := include "base.get" (list $rootCtx "includes") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $includes) "true" }}
    {{- fail "[nginx-config.http] includes: must be array type" }}
  {{- end }}
  {{- range $item := $includes }}
    {{- if not (kindIs "string" $item) }}
      {{- fail "[nginx-config.http] includes: items must be string type" }}
    {{- end }}
    {{- $v := include "base.string.verify" (list $item $const.NGINX.TOKEN) }}
    {{- $lines = append $lines (printf "include %s;" $v) }}
  {{- end }}
  {{- $defaultType := include "base.string.normalize" (include "base.get" (list $rootCtx "defaultType")) | trim }}
  {{- if $defaultType }}
    {{- $lines = append $lines (printf "default_type %s;" $defaultType) }}
  {{- end }}
  {{- range $item := list (list "sendfile" "sendfile") (list "tcpNopush" "tcp_nopush") (list "tcpNodelay" "tcp_nodelay") }}
    {{- $key := index $item 0 }}
    {{- $directive := index $item 1 }}
    {{- $b := include "base.scalar.bool" (include "base.get" (list $rootCtx $key) | trim) }}
    {{- if ne $b "" }}
      {{- $lines = append $lines (printf "%s %s;" $directive (ternary "on" "off" (eq $b "true"))) }}
    {{- end }}
  {{- end }}
  {{- $serverTokens := include "base.scalar.bool" (include "base.get" (list $rootCtx "serverTokens") | trim) }}
  {{- if ne $serverTokens "" }}
    {{- $lines = append $lines (printf "server_tokens %s;" (ternary "on" "off" (eq $serverTokens "true"))) }}
  {{- end }}
  {{- $keepaliveTimeout := include "base.string.normalize" (include "base.get" (list $rootCtx "keepaliveTimeout")) | trim }}
  {{- if $keepaliveTimeout }}
    {{- $keepaliveTimeout = include "base.string.verify" (list $keepaliveTimeout $const.NGINX.TIME) }}
    {{- $lines = append $lines (printf "keepalive_timeout %s;" $keepaliveTimeout) }}
  {{- end }}
  {{- $keepaliveRequests := include "base.scalar.int" (include "base.get" (list $rootCtx "keepaliveRequests")) }}
  {{- if ne $keepaliveRequests "" }}
    {{- $_ := include "base.int.range" (list (atoi $keepaliveRequests) 0) }}
    {{- $lines = append $lines (printf "keepalive_requests %s;" $keepaliveRequests) }}
  {{- end }}
  {{- $clientMaxBodySize := include "base.string.normalize" (include "base.get" (list $rootCtx "clientMaxBodySize")) | trim }}
  {{- if $clientMaxBodySize }}
    {{- $clientMaxBodySize = include "base.string.verify" (list $clientMaxBodySize $const.NGINX.SIZE) }}
    {{- $lines = append $lines (printf "client_max_body_size %s;" $clientMaxBodySize) }}
  {{- end }}
  {{- range $item := list (list "clientBodyTimeout" "client_body_timeout") (list "clientHeaderTimeout" "client_header_timeout") (list "sendTimeout" "send_timeout") }}
    {{- $key := index $item 0 }}
    {{- $directive := index $item 1 }}
    {{- $v := include "base.string.normalize" (include "base.get" (list $rootCtx $key)) | trim }}
    {{- if $v }}
      {{- $v = include "base.string.verify" (list $v $const.NGINX.TIME) }}
      {{- $lines = append $lines (printf "%s %s;" $directive $v) }}
    {{- end }}
  {{- end }}
  {{- $serverNamesHashBucketSize := include "base.scalar.int" (include "base.get" (list $rootCtx "serverNamesHashBucketSize")) }}
  {{- if ne $serverNamesHashBucketSize "" }}
    {{- $_ := include "base.int.range" (list (atoi $serverNamesHashBucketSize) 1) }}
    {{- $lines = append $lines (printf "server_names_hash_bucket_size %s;" $serverNamesHashBucketSize) }}
  {{- end }}
  {{- $typesHashMaxSize := include "base.scalar.int" (include "base.get" (list $rootCtx "typesHashMaxSize")) }}
  {{- if ne $typesHashMaxSize "" }}
    {{- $_ := include "base.int.range" (list (atoi $typesHashMaxSize) 1) }}
    {{- $lines = append $lines (printf "types_hash_max_size %s;" $typesHashMaxSize) }}
  {{- end }}

  {{- $tempPaths := include "base.get" (list $rootCtx "tempPaths") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $tempPaths) "true" }}
    {{- fail "[nginx-config.http] tempPaths: must be map type" }}
  {{- end }}
  {{- if $tempPaths }}
    {{- $lines = append $lines (include "nginx-config.http.tempPaths" $tempPaths) }}
  {{- end }}
  {{- $realIp := include "base.get" (list $rootCtx "realIp") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $realIp) "true" }}
    {{- fail "[nginx-config.http] realIp: must be map type" }}
  {{- end }}
  {{- if $realIp }}
    {{- $lines = append $lines (include "nginx-config.http.realIp" $realIp) }}
  {{- end }}
  {{- $openFileCache := include "base.get" (list $rootCtx "openFileCache") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $openFileCache) "true" }}
    {{- fail "[nginx-config.http] openFileCache: must be map type" }}
  {{- end }}
  {{- if $openFileCache }}
    {{- $lines = append $lines (include "nginx-config.http.openFileCache" $openFileCache) }}
  {{- end }}
  {{- $gzip := include "base.get" (list $rootCtx "gzip") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $gzip) "true" }}
    {{- fail "[nginx-config.http] gzip: must be map type" }}
  {{- end }}
  {{- if $gzip }}
    {{- $lines = append $lines (include "nginx-config.http.gzip" $gzip) }}
  {{- end }}
  {{- $limitReqZones := include "base.get" (list $rootCtx "limitReqZones") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $limitReqZones) "true" }}
    {{- fail "[nginx-config.http] limitReqZones: must be array type" }}
  {{- end }}
  {{- range $item := $limitReqZones }}
    {{- if ne (kindOf $item) "map" }}
      {{- fail "[nginx-config.http] limitReqZones: items must be objects" }}
    {{- end }}
    {{- $lines = append $lines (include "nginx-config.http.limitReqZone" $item) }}
  {{- end }}
  {{- $limitConnZones := include "base.get" (list $rootCtx "limitConnZones") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $limitConnZones) "true" }}
    {{- fail "[nginx-config.http] limitConnZones: must be array type" }}
  {{- end }}
  {{- range $item := $limitConnZones }}
    {{- if ne (kindOf $item) "map" }}
      {{- fail "[nginx-config.http] limitConnZones: items must be objects" }}
    {{- end }}
    {{- $lines = append $lines (include "nginx-config.definitions.limitConnZone" $item) }}
  {{- end }}
  {{- range $item := list (list "limitReqStatus" "limit_req_status") (list "limitConnStatus" "limit_conn_status") }}
    {{- $key := index $item 0 }}
    {{- $directive := index $item 1 }}
    {{- $v := include "base.scalar.int" (include "base.get" (list $rootCtx $key)) }}
    {{- if ne $v "" }}
      {{- $_ := include "base.int.range" (list (atoi $v) 400 599) }}
      {{- $lines = append $lines (printf "%s %s;" $directive $v) }}
    {{- end }}
  {{- end }}
  {{- $limitReqLogLevel := include "base.string.normalize" (include "base.get" (list $rootCtx "limitReqLogLevel")) | trim }}
  {{- if $limitReqLogLevel }}
    {{- $limitReqLogLevel = include "base.string.enum" (list $limitReqLogLevel (list "debug" "info" "notice" "warn" "error" "crit" "alert" "emerg")) }}
    {{- $lines = append $lines (printf "limit_req_log_level %s;" $limitReqLogLevel) }}
  {{- end }}

  {{- $ssl := include "base.get" (list $rootCtx "ssl") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $ssl) "true" }}
    {{- fail "[nginx-config.http] ssl: must be map type" }}
  {{- end }}
  {{- if $ssl }}
    {{- $lines = append $lines (include "nginx-config.http.ssl" $ssl) }}
  {{- end }}
  {{- $resolverValid := include "base.string.normalize" (include "base.get" (list $rootCtx "resolverValid")) | trim }}
  {{- if $resolverValid }}
    {{- $resolverValid = include "base.string.verify" (list $resolverValid $const.NGINX.TIME) }}
  {{- end }}
  {{- $resolver := include "base.string.normalize" (include "base.get" (list $rootCtx "resolver")) | trim }}
  {{- if $resolver }}
    {{- $parts := list "resolver" $resolver }}
    {{- if $resolverValid }}
      {{- $parts = append $parts (printf "valid=%s" $resolverValid) }}
    {{- end }}
    {{- $lines = append $lines (printf "%s;" (join " " $parts)) }}
  {{- end }}
  {{- $resolverTimeout := include "base.string.normalize" (include "base.get" (list $rootCtx "resolverTimeout")) | trim }}
  {{- if $resolverTimeout }}
    {{- $resolverTimeout = include "base.string.verify" (list $resolverTimeout $const.NGINX.TIME) }}
    {{- $lines = append $lines (printf "resolver_timeout %s;" $resolverTimeout) }}
  {{- end }}
  {{- $maps := include "base.get" (list $rootCtx "maps") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $maps) "true" }}
    {{- fail "[nginx-config.http] maps: must be array type" }}
  {{- end }}
  {{- range $item := $maps }}
    {{- if ne (kindOf $item) "map" }}
      {{- fail "[nginx-config.http] maps: items must be objects" }}
    {{- end }}
    {{- $lines = append $lines (include "nginx-config.definitions.map" $item) }}
  {{- end }}
  {{- $proxyCachePaths := include "base.get" (list $rootCtx "proxyCachePaths") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $proxyCachePaths) "true" }}
    {{- fail "[nginx-config.http] proxyCachePaths: must be array type" }}
  {{- end }}
  {{- range $item := $proxyCachePaths }}
    {{- if ne (kindOf $item) "map" }}
      {{- fail "[nginx-config.http] proxyCachePaths: items must be objects" }}
    {{- end }}
    {{- $lines = append $lines (include "nginx-config.http.proxyCachePath" $item) }}
  {{- end }}
  {{- $upstreams := include "base.get" (list $rootCtx "upstreams") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $upstreams) "true" }}
    {{- fail "[nginx-config.http] upstreams: must be array type" }}
  {{- end }}
  {{- range $item := $upstreams }}
    {{- if ne (kindOf $item) "map" }}
      {{- fail "[nginx-config.http] upstreams: items must be objects" }}
    {{- end }}
    {{- $lines = append $lines (include "nginx-config.http.upstream" $item) }}
  {{- end }}
  {{- $servers := include "base.get" (list $rootCtx "servers") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $servers) "true" }}
    {{- fail "[nginx-config.http] servers: must be array type" }}
  {{- end }}
  {{- range $item := $servers }}
    {{- if ne (kindOf $item) "map" }}
      {{- fail "[nginx-config.http] servers: items must be objects" }}
    {{- end }}
    {{- $lines = append $lines (include "nginx-config.http.server" $item) }}
  {{- end }}
  {{- $custom := include "base.get" (list $rootCtx "custom") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $custom) "true" }}
    {{- fail "[nginx-config.http] custom: must be array type" }}
  {{- end }}
  {{- range $item := $custom }}
    {{- if not (kindIs "string" $item) }}
      {{- fail "[nginx-config.http] custom: items must be string type" }}
    {{- end }}
    {{- if ne (trim $item) "" }}
      {{- $lines = append $lines (trim $item) }}
    {{- end }}
  {{- end }}

  {{- $block := list "http {" }}
  {{- range $line := $lines }}
    {{- $block = append $block (indent 4 $line) }}
  {{- end }}
  {{- $block = append $block "}" }}
  {{- join "\n" $block }}
{{- end }}
