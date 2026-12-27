{{- /*
  渲染 add_header 指令集合。

  行为: map 的键为头名、值为字符串；校验头名并输出 add_header <name> "<value>" always;。
  边界: 只输出 add_header 指令；非法输入中断。
  入参: map<string,string>。
  返回值: 若干行 nginx 指令或空输出。
  示例: {{- include "nginx-config.definitions.headers" (dict "X-Frame-Options" "DENY") }}
*/ -}}
{{- define "nginx-config.definitions.headers" -}}
  {{- if not (kindIs "map" .) }}
    {{- fail (printf "[nginx-config.definitions.headers] context: expected map type, got '%s'" (kindOf .)) }}
  {{- end }}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $lines := list }}
  {{- range $name, $value := . }}
    {{- if not (kindIs "string" $name) }}
      {{- fail "[nginx-config.definitions.headers] headers: keys must be string type" }}
    {{- end }}
    {{- $_ := include "base.string.verify" (list $name $const.NGINX.HEADER_NAME) }}
    {{- if not (kindIs "string" $value) }}
      {{- fail (printf "[nginx-config.definitions.headers] %s: expected string type, got '%s'" $name (kindOf $value)) }}
    {{- end }}
    {{- $val := trim $value }}
    {{- if eq $val "" }}
      {{- fail (printf "[nginx-config.definitions.headers] %s: must be non-empty string" $name) }}
    {{- end }}
    {{- $escaped := replace "\"" "\\\"" $val }}
    {{- $lines = append $lines (printf "add_header %s \"%s\" always;" $name $escaped) }}
  {{- end }}
  {{- join "\n" $lines }}
{{- end }}
