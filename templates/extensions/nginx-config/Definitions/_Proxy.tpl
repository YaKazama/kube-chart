{{- /*
  渲染代理指令集合（defaults 与 override 按字段合并，headers 按同名键合并）。

  行为: defaults、override 可选 map；override 高优先级覆盖 defaults；headers 合并后输出；支持超时、重试、缓冲、错误拦截与上游 SSL。
  边界: 只输出 proxy_* 指令集合，不生成 location；非法输入中断。
  入参: map，包含可选 defaults、override。
  返回值: 若干行 nginx 指令或空输出。
  示例: {{- include "nginx-config.definitions.proxy" (dict "defaults" $defaults "override" $override) }}
*/ -}}
{{- define "nginx-config.definitions.proxy" -}}
  {{- $rootCtx := . }}
  {{- if not (kindIs "map" .) }}
    {{- fail (printf "[nginx-config.definitions.proxy] context: expected map type, got '%s'" (kindOf .)) }}
  {{- end }}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $defaults := include "base.get" (list $rootCtx "defaults") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $defaults) "true" }}
    {{- fail "[nginx-config.definitions.proxy] defaults: must be map type" }}
  {{- end }}
  {{- $override := include "base.get" (list $rootCtx "override") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $override) "true" }}
    {{- fail "[nginx-config.definitions.proxy] override: must be map type" }}
  {{- end }}
  {{- $dh := dict }}
  {{- if hasKey $defaults "headers" }}
    {{- if not (kindIs "map" $defaults.headers) }}
      {{- fail "[nginx-config.definitions.proxy] defaults.headers: must be map type" }}
    {{- end }}
    {{- $dh = $defaults.headers }}
  {{- end }}
  {{- $oh := dict }}
  {{- if hasKey $override "headers" }}
    {{- if not (kindIs "map" $override.headers) }}
      {{- fail "[nginx-config.definitions.proxy] override.headers: must be map type" }}
    {{- end }}
    {{- $oh = $override.headers }}
  {{- end }}
  {{- $headers := mustMergeOverwrite (dict) (mustDeepCopy $dh) }}
  {{- $_ := mustMergeOverwrite $headers (mustDeepCopy $oh) }}
  {{- $merged := mustMergeOverwrite (dict) (mustDeepCopy $defaults) }}
  {{- $_ := mustMergeOverwrite $merged (mustDeepCopy $override) }}
  {{- $lines := list }}
  {{- $httpVersion := trim (toString (default "" (index $merged "httpVersion"))) }}
  {{- if $httpVersion }}
    {{- $httpVersion = include "base.string.enum" (list $httpVersion (list "1.0" "1.1")) }}
    {{- $lines = append $lines (printf "proxy_http_version %s;" $httpVersion) }}
  {{- end }}
  {{- if hasKey $merged "redirect" }}
    {{- $redirect := include "base.bool" $merged.redirect }}
    {{- $lines = append $lines (printf "proxy_redirect %s;" (ternary "default" "off" (eq $redirect "true"))) }}
  {{- end }}
  {{- range $name, $value := $headers }}
    {{- if not (kindIs "string" $name) }}
      {{- fail "[nginx-config.definitions.proxy] headers: keys must be string type" }}
    {{- end }}
    {{- $_ := include "base.string.verify" (list $name $const.NGINX.HEADER_NAME) }}
    {{- if not (kindIs "string" $value) }}
      {{- fail (printf "[nginx-config.definitions.proxy] headers.%s: expected string type, got '%s'" $name (kindOf $value)) }}
    {{- end }}
    {{- $val := trim $value }}
    {{- if eq $val "" }}
      {{- fail (printf "[nginx-config.definitions.proxy] headers.%s: must be non-empty string" $name) }}
    {{- end }}
    {{- $lines = append $lines (printf "proxy_set_header %s %s;" $name $val) }}
  {{- end }}
  {{- range $field := list (list "connectTimeout" "proxy_connect_timeout") (list "readTimeout" "proxy_read_timeout") (list "sendTimeout" "proxy_send_timeout") }}
    {{- $key := index $field 0 }}
    {{- $directive := index $field 1 }}
    {{- if hasKey $merged $key }}
      {{- $v := include "base.string.normalize" (toString (index $merged $key)) | trim }}
      {{- $v = include "base.string.verify" (list $v $const.NGINX.TIME) }}
      {{- $lines = append $lines (printf "%s %s;" $directive $v) }}
    {{- end }}
  {{- end }}
  {{- if hasKey $merged "nextUpstream" }}
    {{- $nu := include "base.string.normalize" (toString (index $merged "nextUpstream")) | trim }}
    {{- if eq $nu "" }}
      {{- fail "[nginx-config.definitions.proxy] nextUpstream: must be non-empty string" }}
    {{- end }}
    {{- $lines = append $lines (printf "proxy_next_upstream %s;" $nu) }}
  {{- end }}
  {{- if hasKey $merged "buffering" }}
    {{- $b := include "base.bool" (index $merged "buffering") }}
    {{- $lines = append $lines (printf "proxy_buffering %s;" (ternary "on" "off" (eq $b "true"))) }}
  {{- end }}
  {{- if hasKey $merged "interceptErrors" }}
    {{- $b := include "base.bool" (index $merged "interceptErrors") }}
    {{- $lines = append $lines (printf "proxy_intercept_errors %s;" (ternary "on" "off" (eq $b "true"))) }}
  {{- end }}
  {{- if hasKey $merged "ssl" }}
    {{- $ssl := index $merged "ssl" }}
    {{- if not (kindIs "map" $ssl) }}
      {{- fail "[nginx-config.definitions.proxy] ssl: must be map type" }}
    {{- end }}
    {{- if hasKey $ssl "serverName" }}
      {{- $b := include "base.bool" (index $ssl "serverName") }}
      {{- $lines = append $lines (printf "proxy_ssl_server_name %s;" (ternary "on" "off" (eq $b "true"))) }}
    {{- end }}
    {{- if hasKey $ssl "verify" }}
      {{- $b := include "base.bool" (index $ssl "verify") }}
      {{- $lines = append $lines (printf "proxy_ssl_verify %s;" (ternary "on" "off" (eq $b "true"))) }}
    {{- end }}
    {{- if hasKey $ssl "trustedCertificate" }}
      {{- $v := include "base.string.normalize" (toString (index $ssl "trustedCertificate")) | trim }}
      {{- $_ := include "base.string.verify" (list $v $const.NGINX.TOKEN) }}
      {{- $lines = append $lines (printf "proxy_ssl_trusted_certificate %s;" $v) }}
    {{- end }}
    {{- if hasKey $ssl "name" }}
      {{- $v := include "base.string.normalize" (toString (index $ssl "name")) | trim }}
      {{- if eq $v "" }}
        {{- fail "[nginx-config.definitions.proxy] ssl.name: must be non-empty string" }}
      {{- end }}
      {{- $lines = append $lines (printf "proxy_ssl_name %s;" $v) }}
    {{- end }}
    {{- if hasKey $ssl "verifyDepth" }}
      {{- $vd := include "base.scalar.int" (include "base.get" (list $ssl "verifyDepth")) }}
      {{- if ne $vd "" }}
        {{- $_ := include "base.int.range" (list (atoi $vd) 1) }}
        {{- $lines = append $lines (printf "proxy_ssl_verify_depth %s;" $vd) }}
      {{- end }}
    {{- end }}
  {{- end }}
  {{- join "\n" $lines }}
{{- end }}
