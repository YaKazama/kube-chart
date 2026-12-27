{{- /*
  渲染 mail {} 块（默认不启用）。

  行为: authHttp 可选；servers 可选数组，每项包含 listen、proxyPass 与可选 custom；mail 级支持 custom。
  边界: 仅输出 mail 块；非法输入中断。
  入参: map，对应 nginx.mail。
  返回值: mail 块文本。
  示例: {{- include "nginx-config.mail" (dict "authHttp" "http://auth/validate" "servers" (list (dict "listen" (list (dict "port" 143)) "proxyPass" "imap_backend"))) }}
*/ -}}
{{- define "nginx-config.mail" -}}
  {{- $rootCtx := . }}
  {{- if not (kindIs "map" .) }}
    {{- fail (printf "[nginx-config.mail] context: expected map type, got '%s'" (kindOf .)) }}
  {{- end }}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $lines := list }}
  {{- $authHttp := include "base.string.normalize" (include "base.get" (list $rootCtx "authHttp")) | trim }}
  {{- if $authHttp }}
    {{- $lines = append $lines (printf "auth_http %s;" $authHttp) }}
  {{- end }}
  {{- $servers := include "base.get" (list $rootCtx "servers") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $servers) "true" }}
    {{- fail "[nginx-config.mail] servers: must be array type" }}
  {{- end }}
  {{- range $server := $servers }}
    {{- if ne (kindOf $server) "map" }}
      {{- fail "[nginx-config.mail] servers: items must be objects" }}
    {{- end }}
    {{- $sLines := list }}
    {{- $listenItems := include "base.get" (list $server "listen" (dict "required" true)) | fromYamlArray }}
    {{- if eq (include "base.isFromYamlArrayError" $listenItems) "true" }}
      {{- fail "[nginx-config.mail] servers.listen: must be array type" }}
    {{- end }}
    {{- if not $listenItems }}
      {{- fail "[nginx-config.mail] servers.listen: required non-empty array" }}
    {{- end }}
    {{- range $l := $listenItems }}
      {{- if ne (kindOf $l) "map" }}
        {{- fail "[nginx-config.mail] servers.listen: items must be objects" }}
      {{- end }}
      {{- $port := include "base.scalar.int" (include "base.get" (list $l "port" (dict "required" true))) }}
      {{- if eq $port "" }}
        {{- fail "[nginx-config.mail] servers.listen.port: required integer" }}
      {{- end }}
      {{- $_ := include "base.int.range" (list (atoi $port) 1 65535) }}
      {{- $ssl := include "base.scalar.bool" (include "base.get" (list $l "ssl") | trim) }}
      {{- if eq $ssl "true" }}
        {{- $sLines = append $sLines (printf "listen %s ssl;" $port) }}
      {{- else if eq $ssl "false" }}
        {{- $sLines = append $sLines (printf "listen %s;" $port) }}
      {{- else }}
        {{- $sLines = append $sLines (printf "listen %s;" $port) }}
      {{- end }}
    {{- end }}
    {{- $proxyPass := include "base.string.normalize" (include "base.get" (list $server "proxyPass" (dict "required" true))) | trim }}
    {{- if eq $proxyPass "" }}
      {{- fail "[nginx-config.mail] servers.proxyPass: required non-empty string" }}
    {{- end }}
    {{- $sLines = append $sLines (printf "proxy_pass %s;" $proxyPass) }}
    {{- $serverCustom := include "base.get" (list $server "custom") | fromYamlArray }}
    {{- if eq (include "base.isFromYamlArrayError" $serverCustom) "true" }}
      {{- fail "[nginx-config.mail] servers.custom: must be array type" }}
    {{- end }}
    {{- range $item := $serverCustom }}
      {{- if not (kindIs "string" $item) }}
        {{- fail "[nginx-config.mail] servers.custom: items must be string type" }}
      {{- end }}
      {{- if ne (trim $item) "" }}
        {{- $sLines = append $sLines (trim $item) }}
      {{- end }}
    {{- end }}
    {{- $block := list "server {" }}
    {{- range $line := $sLines }}
      {{- $block = append $block (indent 4 $line) }}
    {{- end }}
    {{- $block = append $block "}" }}
    {{- $lines = append $lines (join "\n" $block) }}
  {{- end }}
  {{- $custom := include "base.get" (list $rootCtx "custom") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $custom) "true" }}
    {{- fail "[nginx-config.mail] custom: must be array type" }}
  {{- end }}
  {{- range $item := $custom }}
    {{- if not (kindIs "string" $item) }}
      {{- fail "[nginx-config.mail] custom: items must be string type" }}
    {{- end }}
    {{- if ne (trim $item) "" }}
      {{- $lines = append $lines (trim $item) }}
    {{- end }}
  {{- end }}
  {{- $mail := list "mail {" }}
  {{- range $line := $lines }}
    {{- $mail = append $mail (indent 4 $line) }}
  {{- end }}
  {{- $mail = append $mail "}" }}
  {{- join "\n" $mail }}
{{- end }}
