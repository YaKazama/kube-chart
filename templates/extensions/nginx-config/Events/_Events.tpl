{{- /*
  渲染 events {} 块。

  行为: 支持 workerConnections、use、multiAccept 与 custom。
  边界: 仅输出 events 块；非法输入中断。
  入参: map，对应 nginx.events。
  返回值: events 块文本。
  示例: {{- include "nginx-config.events" (dict "workerConnections" 4096) }}
*/ -}}
{{- define "nginx-config.events" -}}
  {{- $rootCtx := . }}
  {{- if not (kindIs "map" .) }}
    {{- fail (printf "[nginx-config.events] context: expected map type, got '%s'" (kindOf .)) }}
  {{- end }}
  {{- $lines := list }}
  {{- $wc := include "base.scalar.int" (include "base.get" (list $rootCtx "workerConnections")) }}
  {{- if ne $wc "" }}
    {{- $_ := include "base.int.range" (list (atoi $wc) 1) }}
    {{- $lines = append $lines (printf "worker_connections %s;" $wc) }}
  {{- end }}
  {{- $use := include "base.string.normalize" (include "base.get" (list $rootCtx "use")) | trim }}
  {{- if $use }}
    {{- $use = include "base.string.enum" (list $use (list "/dev/poll" "epoll" "eventport" "kqueue" "poll" "select")) }}
    {{- $lines = append $lines (printf "use %s;" $use) }}
  {{- end }}
  {{- $multiAccept := include "base.scalar.bool" (include "base.get" (list $rootCtx "multiAccept") | trim) }}
  {{- if ne $multiAccept "" }}
    {{- $lines = append $lines (printf "multi_accept %s;" (ternary "on" "off" (eq $multiAccept "true"))) }}
  {{- end }}
  {{- $custom := include "base.get" (list $rootCtx "custom") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $custom) "true" }}
    {{- fail "[nginx-config.events] custom: must be array type" }}
  {{- end }}
  {{- range $item := $custom }}
    {{- if not (kindIs "string" $item) }}
      {{- fail "[nginx-config.events] custom: items must be string type" }}
    {{- end }}
    {{- if ne (trim $item) "" }}
      {{- $lines = append $lines (trim $item) }}
    {{- end }}
  {{- end }}
  {{- $block := list "events {" }}
  {{- range $line := $lines }}
    {{- $block = append $block (indent 4 $line) }}
  {{- end }}
  {{- $block = append $block "}" }}
  {{- join "\n" $block }}
{{- end }}
