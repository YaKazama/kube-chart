{{- /*
  渲染真实客户端 IP 指令。

  行为: trusted 可选 IP/CIDR 数组；header 可选枚举；recursive 可选布尔。
  边界: 只输出 real_ip 相关指令；非法地址中断。
  入参: map，包含可选 trusted、header、recursive。
  返回值: 若干行 nginx 指令。
  示例: {{- include "nginx-config.http.realIp" (dict "trusted" (list "10.0.0.0/8") "header" "X-Forwarded-For" "recursive" true) }}
*/ -}}
{{- define "nginx-config.http.realIp" -}}
  {{- $rootCtx := . }}
  {{- if not (kindIs "map" .) }}
    {{- fail (printf "[nginx-config.http.realIp] context: expected map type, got '%s'" (kindOf .)) }}
  {{- end }}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $lines := list }}
  {{- $trusted := include "base.get" (list $rootCtx "trusted") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $trusted) "true" }}
    {{- fail "[nginx-config.http.realIp] trusted: must be array type" }}
  {{- end }}
  {{- range $item := $trusted }}
    {{- if not (kindIs "string" $item) }}
      {{- fail "[nginx-config.http.realIp] trusted: items must be string type" }}
    {{- end }}
    {{- $v := trim $item }}
    {{- if contains "/" $v }}
      {{- $v = include "base.net.cidr" $v }}
    {{- else if not (or (mustRegexMatch $const.NET.IPV4 $v) (mustRegexMatch $const.NET.IPV6 $v)) }}
      {{- fail (printf "[nginx-config.http.realIp] trusted: invalid IP or CIDR '%s'" $v) }}
    {{- end }}
    {{- $lines = append $lines (printf "set_real_ip_from %s;" $v) }}
  {{- end }}
  {{- $header := include "base.string.normalize" (include "base.get" (list $rootCtx "header")) | trim }}
  {{- if $header }}
    {{- $header = include "base.string.enum" (list $header (list "X-Real-IP" "X-Forwarded-For" "proxy_protocol")) }}
    {{- $lines = append $lines (printf "real_ip_header %s;" $header) }}
  {{- end }}
  {{- $recursive := include "base.scalar.bool" (include "base.get" (list $rootCtx "recursive") | trim) }}
  {{- if ne $recursive "" }}
    {{- $lines = append $lines (printf "real_ip_recursive %s;" (ternary "on" "off" (eq $recursive "true"))) }}
  {{- end }}
  {{- join "\n" $lines }}
{{- end }}
