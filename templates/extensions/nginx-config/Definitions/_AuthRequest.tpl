{{- /*
  渲染前向认证指令。

  行为: uri 必填；set 可选 map；输出 auth_request 与 auth_request_set。
  边界: 只输出认证相关指令；非法输入中断。
  入参: map，包含必填 uri，可选 set。
  返回值: 若干行 nginx 指令。
  示例: {{- include "nginx-config.definitions.authRequest" (dict "uri" "/_auth" "set" (dict "$auth_user" "$upstream_http_x_user")) }}
*/ -}}
{{- define "nginx-config.definitions.authRequest" -}}
  {{- $rootCtx := . }}
  {{- if not (kindIs "map" .) }}
    {{- fail (printf "[nginx-config.definitions.authRequest] context: expected map type, got '%s'" (kindOf .)) }}
  {{- end }}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $uri := include "base.string.normalize" (include "base.get" (list $rootCtx "uri" (dict "required" true))) | trim }}
  {{- $_ := include "base.string.verify" (list $uri $const.NGINX.TOKEN) }}
  {{- $lines := list (printf "auth_request %s;" $uri) }}
  {{- $set := include "base.get" (list $rootCtx "set") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $set) "true" }}
    {{- fail "[nginx-config.definitions.authRequest] set: must be map type" }}
  {{- end }}
  {{- range $k, $v := $set }}
    {{- if not (kindIs "string" $v) }}
      {{- fail (printf "[nginx-config.definitions.authRequest] set.%v: expected string type" $k) }}
    {{- end }}
    {{- $_ := include "base.string.verify" (list (toString $k) $const.NGINX.VARIABLE) }}
    {{- $lines = append $lines (printf "auth_request_set %s %s;" (toString $k) (trim $v)) }}
  {{- end }}
  {{- join "\n" $lines }}
{{- end }}
