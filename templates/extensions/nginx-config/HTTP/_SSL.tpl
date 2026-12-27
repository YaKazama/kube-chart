{{- /*
  渲染 http 级 SSL 公共参数。

  行为: protocols 可选 tokens 枚举；ciphers 可选非空；布尔项按 on/off 输出；时间/路径项校验后输出。
  边界: 不输出证书文件；非法输入中断。
  入参: map，包含可选 protocols、ciphers、preferServerCiphers、sessionTimeout、sessionCache、sessionTickets、ocspStapling、ocspVerify、trustedCertificate、dhparam。
  返回值: 若干行 nginx 指令。
  示例: {{- include "nginx-config.http.ssl" (dict "protocols" "TLSv1.2 TLSv1.3") }}
*/ -}}
{{- define "nginx-config.http.ssl" -}}
  {{- $rootCtx := . }}
  {{- if not (kindIs "map" .) }}
    {{- fail (printf "[nginx-config.http.ssl] context: expected map type, got '%s'" (kindOf .)) }}
  {{- end }}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $lines := list }}
  {{- $protocols := include "base.string.normalize" (include "base.get" (list $rootCtx "protocols")) | trim }}
  {{- if $protocols }}
    {{- $out := list }}
    {{- range $token := splitList " " $protocols }}
      {{- $v := include "base.string.enum" (list $token (list "SSLv2" "SSLv3" "TLSv1" "TLSv1.1" "TLSv1.2" "TLSv1.3")) }}
      {{- $out = append $out $v }}
    {{- end }}
    {{- $lines = append $lines (printf "ssl_protocols %s;" (join " " $out)) }}
  {{- end }}
  {{- $ciphers := include "base.string.normalize" (include "base.get" (list $rootCtx "ciphers")) | trim }}
  {{- if $ciphers }}
    {{- $lines = append $lines (printf "ssl_ciphers %s;" $ciphers) }}
  {{- end }}
  {{- range $item := list (list "preferServerCiphers" "ssl_prefer_server_ciphers") (list "sessionTickets" "ssl_session_tickets") (list "ocspStapling" "ssl_stapling") (list "ocspVerify" "ssl_stapling_verify") }}
    {{- $key := index $item 0 }}
    {{- $directive := index $item 1 }}
    {{- $b := include "base.scalar.bool" (include "base.get" (list $rootCtx $key) | trim) }}
    {{- if ne $b "" }}
      {{- $lines = append $lines (printf "%s %s;" $directive (ternary "on" "off" (eq $b "true"))) }}
    {{- end }}
  {{- end }}
  {{- $sessionTimeout := include "base.string.normalize" (include "base.get" (list $rootCtx "sessionTimeout")) | trim }}
  {{- if $sessionTimeout }}
    {{- $sessionTimeout = include "base.string.verify" (list $sessionTimeout $const.NGINX.TIME) }}
    {{- $lines = append $lines (printf "ssl_session_timeout %s;" $sessionTimeout) }}
  {{- end }}
  {{- $sessionCache := include "base.string.normalize" (include "base.get" (list $rootCtx "sessionCache")) | trim }}
  {{- if $sessionCache }}
    {{- $lines = append $lines (printf "ssl_session_cache %s;" $sessionCache) }}
  {{- end }}
  {{- range $item := list (list "trustedCertificate" "ssl_trusted_certificate") (list "dhparam" "ssl_dhparam") }}
    {{- $key := index $item 0 }}
    {{- $directive := index $item 1 }}
    {{- $v := include "base.string.normalize" (include "base.get" (list $rootCtx $key)) | trim }}
    {{- if $v }}
      {{- $v = include "base.string.verify" (list $v $const.NGINX.TOKEN) }}
      {{- $lines = append $lines (printf "%s %s;" $directive $v) }}
    {{- end }}
  {{- end }}
  {{- join "\n" $lines }}
{{- end }}
