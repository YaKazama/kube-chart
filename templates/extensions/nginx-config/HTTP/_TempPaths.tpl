{{- /*
  渲染临时目录指令。

  行为: 读取 clientBody、proxy，输出 client_body_temp_path 与 proxy_temp_path。
  边界: 只输出存在的路径；非法路径中断。
  入参: map，包含可选 clientBody、proxy。
  返回值: 若干行 nginx 指令或空输出。
  示例: {{- include "nginx-config.http.tempPaths" (dict "clientBody" "/var/cache/nginx/client_temp") }}
*/ -}}
{{- define "nginx-config.http.tempPaths" -}}
  {{- $rootCtx := . }}
  {{- if not (kindIs "map" .) }}
    {{- fail (printf "[nginx-config.http.tempPaths] context: expected map type, got '%s'" (kindOf .)) }}
  {{- end }}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $lines := list }}
  {{- range $item := list (list "clientBody" "client_body_temp_path") (list "proxy" "proxy_temp_path") }}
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
