{{- /*
  渲染 gateway.networking.k8s.io/v1 的 Listener 字段片段。

  行为 (按 API 字段顺序):
    - name (SectionName，必填): 1～253 字符 DNS 子域名，输入转小写后校验并输出。
    - hostname (Hostname，可选): 最长 253 字符，输入转小写后校验并拒绝 IP 地址；省略时不输出。
    - port (PortNumber，必填): 1～65535 的整数端口。
    - protocol (ProtocolType，必填): 核心协议 HTTP、HTTPS、TLS、TCP、UDP（大小写不敏感并归一化为官方大写）或官方格式的 `<dns-subdomain>/<path>` 自定义协议，总长 1～255。
    - tls (ListenerTLSConfig，可选): 原生 ListenerTLSConfig 对象，委托 gateway-api.definitions.listenerTLSConfig；协议为 HTTPS 或 TLS 时必填，协议为 HTTP、TCP 或 UDP 时禁止。
    - allowedRoutes (AllowedRoutes，可选): 原生 AllowedRoutes 对象，委托 gateway-api.definitions.allowedRoutes；空对象或 null 时省略。
    - filters (ListenerFilters，可选，实验性): 原生 ListenerFilters 对象，委托 gateway-api.definitions.listenerFilters；仅协议为 HTTP 或 HTTPS 时允许。

  边界: 只接收 Listener 对象 map；字段类型、枚举、格式、端口范围、协议/tls/filters 跨字段约束或子模板输出非法时中断。
  入参: Listener 对象 map，包含必填 name、port、protocol 与可选 hostname、tls、allowedRoutes、filters。
  返回值: 不含父键的 Listener YAML 字段片段。

  示例:
    {{- include "gateway-api.definitions.listener" (dict "name" "web" "port" 80 "protocol" "HTTP") }}
*/ -}}
{{- define "gateway-api.definitions.listener" -}}
  {{- $const := include "base.env" "" | fromYaml }}

  {{- /* name（SectionName，必填）: 小写 DNS 子域名，最长 253 字符。 */ -}}
  {{- $name := include "base.string.normalize" (include "base.get" (list . "name" (dict "required" true))) | trim | lower }}
  {{- if or (not $name) (gt (len (splitList "" $name)) 253) (not (mustRegexMatch $const.GATEWAY.SECTION_NAME $name)) }}
    {{- fail "[gateway-api.definitions.listener] name: expected a DNS subdomain of 1 to 253 characters, e.g. web or web.example.com" }}
  {{- end }}

  {{- /* hostname（Hostname，可选）: 小写主机名，最长 253 字符并拒绝 IP 地址；空白时省略。 */ -}}
  {{- $hostname := include "base.string.normalize" (include "base.get" (list . "hostname")) | trim | lower }}
  {{- if $hostname }}
    {{- if or (gt (len (splitList "" $hostname)) 253) (not (mustRegexMatch $const.GATEWAY.HOSTNAME $hostname)) }}
      {{- fail "[gateway-api.definitions.listener] hostname: expected a Hostname up to 253 characters, e.g. example.com or *.example.com" }}
    {{- end }}
    {{- if mustRegexMatch $const.NET.IPV4 $hostname }}
      {{- fail "[gateway-api.definitions.listener] hostname: IP addresses are not allowed" }}
    {{- end }}
  {{- end }}

  {{- /* port（PortNumber，必填）: 1～65535 端口号。 */ -}}
  {{- $port := include "base.scalar.int" (include "base.get" (list . "port" (dict "allowEmpty" false "required" true))) }}
  {{- $portValue := "" }}
  {{- if ne $port "" }}
    {{- $portValue = include "base.port" $port }}
  {{- end }}

  {{- /* protocol（ProtocolType，必填）: 核心协议枚举或域名前缀自定义协议。 */ -}}
  {{- $protocolRaw := include "base.get" (list . "protocol" (dict "required" true)) }}
  {{- $protocol := include "base.string.normalize" $protocolRaw | trim }}
  {{- if or (lt (len (splitList "" $protocol)) 1) (gt (len (splitList "" $protocol)) 255) }}
    {{- fail "[gateway-api.definitions.listener] protocol: expected 1 to 255 characters" }}
  {{- end }}
  {{- $coreProtocols := list "HTTP" "HTTPS" "TLS" "TCP" "UDP" }}
  {{- if has (lower $protocol) (list "http" "https" "tls" "tcp" "udp") }}
    {{- $protocol = include "base.string.enum" (list $protocol $coreProtocols) }}
  {{- else }}
    {{- if or (not (contains "/" $protocol)) (not (mustRegexMatch $const.GATEWAY.GATEWAY.PROTOCOL $protocol)) }}
      {{- fail "[gateway-api.definitions.listener] protocol: expected HTTP, HTTPS, TLS, TCP, UDP or a domain-prefixed protocol like example.com/bar" }}
    {{- end }}
  {{- end }}
  {{- $isTlsProtocol := or (eq $protocol "HTTPS") (eq $protocol "TLS") }}
  {{- $isHttpProtocol := or (eq $protocol "HTTP") (eq $protocol "HTTPS") }}
  {{- $isForbiddenTlsProtocol := or (eq $protocol "HTTP") (eq $protocol "TCP") (eq $protocol "UDP") }}

  {{- /* tls（ListenerTLSConfig，可选）: 协议为 HTTPS/TLS 必填，HTTP/TCP/UDP 禁止；原生对象委托 gateway-api.definitions.listenerTLSConfig。 */ -}}
  {{- $_tlsPresent := or (and (hasKey . "tls") (ne (kindOf (get . "tls")) "invalid")) (and (hasKey . "tlsAlias") (ne (kindOf (get . "tlsAlias")) "invalid")) }}
  {{- $tlsOutput := dict }}
  {{- if $_tlsPresent }}
    {{- if $isForbiddenTlsProtocol }}
      {{- fail "[gateway-api.definitions.listener] tls: invalid when protocol is HTTP, TCP or UDP" }}
    {{- end }}
    {{- $_tlsRaw := include "base.get" (list . "tls") }}
    {{- $tls := dict }}
    {{- if ne (trim $_tlsRaw) "" }}
      {{- $_tlsParsed := $_tlsRaw | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_tlsParsed) "true" }}
        {{- fail "[gateway-api.definitions.listener] tls: must be object type" }}
      {{- end }}
      {{- if not (kindIs "map" $_tlsParsed) }}
        {{- fail "[gateway-api.definitions.listener] tls: must be object type" }}
      {{- end }}
      {{- $tls = $_tlsParsed }}
    {{- else }}
      {{- $_tlsIsMap := or (and (hasKey . "tls") (kindIs "map" (get . "tls"))) (and (hasKey . "tlsAlias") (kindIs "map" (get . "tlsAlias"))) }}
      {{- if not $_tlsIsMap }}
        {{- fail "[gateway-api.definitions.listener] tls: must be object type" }}
      {{- end }}
      {{- $tls = dict }}
    {{- end }}
    {{- $_tlsRendered := include "gateway-api.definitions.listenerTLSConfig" $tls | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_tlsRendered) "true" }}
      {{- fail "[gateway-api.definitions.listener] tls: gateway-api.definitions.listenerTLSConfig returned invalid YAML" }}
    {{- end }}
    {{- if empty $_tlsRendered }}
      {{- fail "[gateway-api.definitions.listener] tls: gateway-api.definitions.listenerTLSConfig returned empty output" }}
    {{- end }}
    {{- $tlsOutput = $_tlsRendered }}
  {{- else if $isTlsProtocol }}
    {{- fail "[gateway-api.definitions.listener] tls: required when protocol is HTTPS or TLS" }}
  {{- end }}

  {{- /* allowedRoutes（AllowedRoutes，可选）: 原生对象，委托 gateway-api.definitions.allowedRoutes。 */ -}}
  {{- $_allowedRoutesPresent := or (and (hasKey . "allowedRoutes") (ne (kindOf (get . "allowedRoutes")) "invalid")) (and (hasKey . "allowedRoutesAlias") (ne (kindOf (get . "allowedRoutesAlias")) "invalid")) }}
  {{- $allowedRoutesOutput := dict }}
  {{- if $_allowedRoutesPresent }}
    {{- $_allowedRoutesRaw := include "base.get" (list . "allowedRoutes") }}
    {{- $allowedRoutes := dict }}
    {{- if ne (trim $_allowedRoutesRaw) "" }}
      {{- $_allowedRoutesParsed := $_allowedRoutesRaw | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_allowedRoutesParsed) "true" }}
        {{- fail "[gateway-api.definitions.listener] allowedRoutes: must be object type" }}
      {{- end }}
      {{- if not (kindIs "map" $_allowedRoutesParsed) }}
        {{- fail "[gateway-api.definitions.listener] allowedRoutes: must be object type" }}
      {{- end }}
      {{- $allowedRoutes = $_allowedRoutesParsed }}
    {{- else }}
      {{- $_allowedRoutesIsMap := or (and (hasKey . "allowedRoutes") (kindIs "map" (get . "allowedRoutes"))) (and (hasKey . "allowedRoutesAlias") (kindIs "map" (get . "allowedRoutesAlias"))) }}
      {{- if not $_allowedRoutesIsMap }}
        {{- fail "[gateway-api.definitions.listener] allowedRoutes: must be object type" }}
      {{- end }}
      {{- $allowedRoutes = dict }}
    {{- end }}
    {{- if $allowedRoutes }}
      {{- $_allowedRoutesRendered := include "gateway-api.definitions.allowedRoutes" $allowedRoutes | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_allowedRoutesRendered) "true" }}
        {{- fail "[gateway-api.definitions.listener] allowedRoutes: gateway-api.definitions.allowedRoutes returned invalid YAML" }}
      {{- end }}
      {{- if $_allowedRoutesRendered }}
        {{- $allowedRoutesOutput = $_allowedRoutesRendered }}
      {{- end }}
    {{- end }}
  {{- end }}

  {{- /* filters（ListenerFilters，可选，实验性）: 仅协议为 HTTP 或 HTTPS 时允许；原生对象委托 gateway-api.definitions.listenerFilters。 */ -}}
  {{- $_filtersPresent := or (and (hasKey . "filters") (ne (kindOf (get . "filters")) "invalid")) (and (hasKey . "filtersAlias") (ne (kindOf (get . "filtersAlias")) "invalid")) }}
  {{- $filtersOutput := dict }}
  {{- if $_filtersPresent }}
    {{- if not $isHttpProtocol }}
      {{- fail "[gateway-api.definitions.listener] filters: only allowed when protocol is HTTP or HTTPS" }}
    {{- end }}
    {{- $_filtersRaw := include "base.get" (list . "filters") }}
    {{- $filters := dict }}
    {{- if ne (trim $_filtersRaw) "" }}
      {{- $_filtersParsed := $_filtersRaw | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_filtersParsed) "true" }}
        {{- fail "[gateway-api.definitions.listener] filters: must be object type" }}
      {{- end }}
      {{- if not (kindIs "map" $_filtersParsed) }}
        {{- fail "[gateway-api.definitions.listener] filters: must be object type" }}
      {{- end }}
      {{- $filters = $_filtersParsed }}
    {{- else }}
      {{- $_filtersIsMap := or (and (hasKey . "filters") (kindIs "map" (get . "filters"))) (and (hasKey . "filtersAlias") (kindIs "map" (get . "filtersAlias"))) }}
      {{- if not $_filtersIsMap }}
        {{- fail "[gateway-api.definitions.listener] filters: must be object type" }}
      {{- end }}
      {{- $filters = dict }}
    {{- end }}
    {{- if $filters }}
      {{- $_filtersRendered := include "gateway-api.definitions.listenerFilters" $filters | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_filtersRendered) "true" }}
        {{- fail "[gateway-api.definitions.listener] filters: gateway-api.definitions.listenerFilters returned invalid YAML" }}
      {{- end }}
      {{- if $_filtersRendered }}
        {{- $filtersOutput = $_filtersRendered }}
      {{- end }}
    {{- end }}
  {{- end }}

  {{- include "base.field" (list "name" (quote $name) "base.rawString") }}
  {{- if $hostname }}
    {{- include "base.field" (list "hostname" (quote $hostname) "base.rawString") }}
  {{- end }}
  {{- if ne $portValue "" }}
    {{- include "base.field" (list "port" $portValue "base.int") }}
  {{- end }}
  {{- include "base.field" (list "protocol" (quote $protocol) "base.rawString") }}
  {{- if $tlsOutput }}
    {{- include "base.field" (list "tls" $tlsOutput "base.map") }}
  {{- end }}
  {{- if $allowedRoutesOutput }}
    {{- include "base.field" (list "allowedRoutes" $allowedRoutesOutput "base.map") }}
  {{- end }}
  {{- if $filtersOutput }}
    {{- include "base.field" (list "filters" $filtersOutput "base.map") }}
  {{- end }}
{{- end }}
