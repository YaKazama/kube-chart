{{- /*
  渲染完整或片段 nginx 配置文本。

  行为: 按 main、events、http、stream、mail 顺序渲染输入中存在的顶层段。
  边界: 缺失段不输出；不注入默认指令；非法输入中断。
  入参: map，包含可选 main、events、http、stream、mail。
  返回值: nginx 配置文本。
  示例: {{- include "nginx-config.config" .Values.nginx }}
*/ -}}
{{- define "nginx-config.config" -}}
  {{- $rootCtx := . }}
  {{- if not (kindIs "map" .) }}
    {{- fail (printf "[nginx-config.config] context: expected map type, got '%s'" (kindOf .)) }}
  {{- end }}
  {{- $blocks := list }}
  {{- range $item := list (list "main" "nginx-config.main") (list "events" "nginx-config.events") (list "http" "nginx-config.http") (list "stream" "nginx-config.stream") (list "mail" "nginx-config.mail") }}
    {{- $key := index $item 0 }}
    {{- $template := index $item 1 }}
    {{- $raw := include "base.get" (list $rootCtx $key) }}
    {{- if ne (trim $raw) "" }}
      {{- $section := $raw | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $section) "true" }}
        {{- fail (printf "[nginx-config.config] %s: must be map type" $key) }}
      {{- end }}
      {{- $rendered := include $template $section }}
      {{- if $rendered }}
        {{- $blocks = append $blocks $rendered }}
      {{- end }}
    {{- end }}
  {{- end }}
  {{- join "\n" $blocks }}
{{- end }}
