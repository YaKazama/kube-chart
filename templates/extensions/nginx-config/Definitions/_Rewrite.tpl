{{- /*
  渲染 rewrite 指令列表。

  行为: 入参为 string 数组；每项非空；输出 rewrite <rule>;。
  边界: 只输出 rewrite 指令；非数组或空项中断。
  入参: string 数组。
  返回值: 若干行 nginx 指令。
  示例: {{- include "nginx-config.definitions.rewrite" (list "^/old/(.*)$ /new/$1 break") }}
*/ -}}
{{- define "nginx-config.definitions.rewrite" -}}
  {{- if not (kindIs "slice" .) }}
    {{- fail (printf "[nginx-config.definitions.rewrite] context: expected array type, got '%s'" (kindOf .)) }}
  {{- end }}
  {{- $lines := list }}
  {{- range $item := . }}
    {{- if not (kindIs "string" $item) }}
      {{- fail "[nginx-config.definitions.rewrite] items: expected string type" }}
    {{- end }}
    {{- $rule := trim $item }}
    {{- if eq $rule "" }}
      {{- fail "[nginx-config.definitions.rewrite] items: must be non-empty" }}
    {{- end }}
    {{- $lines = append $lines (printf "rewrite %s;" $rule) }}
  {{- end }}
  {{- join "\n" $lines }}
{{- end }}
