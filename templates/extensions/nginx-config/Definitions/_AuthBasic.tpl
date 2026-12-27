{{- /*
  渲染基础认证指令。

  行为: realm 必填非空；userFile 必填路径；输出 auth_basic 与 auth_basic_user_file。
  边界: 只输出认证指令；非法输入中断。
  入参: map，包含必填 realm、userFile。
  返回值: 两行 nginx 指令。
  示例: {{- include "nginx-config.definitions.authBasic" (dict "realm" "Admin" "userFile" "/etc/nginx/auth/htpasswd") }}
*/ -}}
{{- define "nginx-config.definitions.authBasic" -}}
  {{- $rootCtx := . }}
  {{- if not (kindIs "map" .) }}
    {{- fail (printf "[nginx-config.definitions.authBasic] context: expected map type, got '%s'" (kindOf .)) }}
  {{- end }}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $realm := include "base.string.normalize" (include "base.get" (list $rootCtx "realm" (dict "required" true))) | trim }}
  {{- $userFile := include "base.string.normalize" (include "base.get" (list $rootCtx "userFile" (dict "required" true))) | trim }}
  {{- if eq $realm "" }}
    {{- fail "[nginx-config.definitions.authBasic] realm: required non-empty string" }}
  {{- end }}
  {{- $_ := include "base.string.verify" (list $userFile $const.NGINX.TOKEN) }}
  {{- $lines := list (printf "auth_basic \"%s\";" (replace "\"" "\\\"" $realm)) (printf "auth_basic_user_file %s;" $userFile) }}
  {{- join "\n" $lines }}
{{- end }}
