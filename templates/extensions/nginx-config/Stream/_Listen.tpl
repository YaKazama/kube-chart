{{- /*
  渲染单条 stream listen 指令。

  行为: port 必填 1-65535；udp、ssl、proxyProtocol、ipv6 可选布尔。
  边界: 只输出一条 listen；非法输入中断。
  入参: map，包含必填 port，可选 udp、ssl、proxyProtocol、ipv6。
  返回值: 一行 nginx 指令。
  示例: {{- include "nginx-config.stream.listen" (dict "port" 53 "udp" true) }}
*/ -}}
{{- define "nginx-config.stream.listen" -}}
  {{- $rootCtx := . }}
  {{- if not (kindIs "map" .) }}
    {{- fail (printf "[nginx-config.stream.listen] context: expected map type, got '%s'" (kindOf .)) }}
  {{- end }}
  {{- $port := include "base.scalar.int" (include "base.get" (list $rootCtx "port" (dict "required" true))) }}
  {{- if eq $port "" }}
    {{- fail "[nginx-config.stream.listen] port: required integer" }}
  {{- end }}
  {{- $_ := include "base.int.range" (list (atoi $port) 1 65535) }}
  {{- $ipv6 := include "base.scalar.bool" (include "base.get" (list $rootCtx "ipv6") | trim) }}
  {{- $target := $port }}
  {{- if eq $ipv6 "true" }}
    {{- $target = printf "[::]:%s" $port }}
  {{- end }}
  {{- $parts := list "listen" $target }}
  {{- range $flag := list (list "udp" "udp") (list "ssl" "ssl") (list "proxyProtocol" "proxy_protocol") }}
    {{- $key := index $flag 0 }}
    {{- $token := index $flag 1 }}
    {{- $b := include "base.scalar.bool" (include "base.get" (list $rootCtx $key) | trim) }}
    {{- if eq $b "true" }}
      {{- $parts = append $parts $token }}
    {{- end }}
  {{- end }}
  {{- printf "%s;" (join " " $parts) }}
{{- end }}
