{{- /*
  渲染 server / stream server 的证书与双向 TLS 指令。

  行为: certificate 与 certificateKey 必填；verifyClient 可选枚举 on/off/optional/optional_no_ca；clientCertificate、verifyDepth 可选。
  边界: 不输出 ssl 公共协议参数；非法输入中断。
  入参: map，包含必填 certificate、certificateKey，可选 verifyClient、clientCertificate、verifyDepth。
  返回值: 若干行 nginx 指令。
  示例: {{- include "nginx-config.definitions.serverSSL" (dict "certificate" "/etc/tls/tls.crt" "certificateKey" "/etc/tls/tls.key") }}
*/ -}}
{{- define "nginx-config.definitions.serverSSL" -}}
  {{- $rootCtx := . }}
  {{- if not (kindIs "map" .) }}
    {{- fail (printf "[nginx-config.definitions.serverSSL] context: expected map type, got '%s'" (kindOf .)) }}
  {{- end }}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $lines := list }}
  {{- $cert := include "base.string.normalize" (include "base.get" (list $rootCtx "certificate" (dict "required" true))) | trim }}
  {{- $key := include "base.string.normalize" (include "base.get" (list $rootCtx "certificateKey" (dict "required" true))) | trim }}
  {{- $_ := include "base.string.verify" (list $cert $const.NGINX.TOKEN) }}
  {{- $_ := include "base.string.verify" (list $key $const.NGINX.TOKEN) }}
  {{- $lines = append $lines (printf "ssl_certificate %s;" $cert) }}
  {{- $lines = append $lines (printf "ssl_certificate_key %s;" $key) }}
  {{- $clientCert := include "base.string.normalize" (include "base.get" (list $rootCtx "clientCertificate")) | trim }}
  {{- if $clientCert }}
    {{- $_ := include "base.string.verify" (list $clientCert $const.NGINX.TOKEN) }}
    {{- $lines = append $lines (printf "ssl_client_certificate %s;" $clientCert) }}
  {{- end }}
  {{- $verifyClient := include "base.string.normalize" (include "base.get" (list $rootCtx "verifyClient")) | trim }}
  {{- if $verifyClient }}
    {{- $verifyClient = include "base.string.enum" (list $verifyClient (list "on" "off" "optional" "optional_no_ca")) }}
    {{- $lines = append $lines (printf "ssl_verify_client %s;" $verifyClient) }}
  {{- end }}
  {{- $verifyDepthRaw := include "base.get" (list $rootCtx "verifyDepth") }}
  {{- $verifyDepth := include "base.scalar.int" $verifyDepthRaw }}
  {{- if ne $verifyDepth "" }}
    {{- $_ := include "base.int.range" (list (atoi $verifyDepth) 1) }}
    {{- $lines = append $lines (printf "ssl_verify_depth %s;" $verifyDepth) }}
  {{- end }}
  {{- join "\n" $lines }}
{{- end }}
