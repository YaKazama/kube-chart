{{- /*
  渲染 main 全局上下文指令。

  行为: 支持 workerProcesses、workerRlimitNofile、loadModules 与 custom；workerProcesses 接受 auto 或正整数。
  边界: 不输出 events/http 等块；非法输入中断。
  入参: map，对应 nginx.main。
  返回值: main 全局指令文本（无花括号块）。
  示例: {{- include "nginx-config.main" (dict "workerProcesses" "auto") }}
*/ -}}
{{- define "nginx-config.main" -}}
  {{- $rootCtx := . }}
  {{- if not (kindIs "map" .) }}
    {{- fail (printf "[nginx-config.main] context: expected map type, got '%s'" (kindOf .)) }}
  {{- end }}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $lines := list }}
  {{- $wpRaw := include "base.get" (list $rootCtx "workerProcesses") }}
  {{- if ne (trim $wpRaw) "" }}
    {{- $wp := include "base.scalar" $wpRaw | fromYaml }}
    {{- $wpKind := $wp.kind }}
    {{- if eq $wpKind "string" }}
      {{- $v := trim $wp.value }}
      {{- if ne $v "auto" }}
        {{- $n := include "base.scalar.int" $v }}
        {{- if eq $n "" }}
          {{- fail "[nginx-config.main] workerProcesses: must be 'auto' or positive integer" }}
        {{- end }}
        {{- $_ := include "base.int.range" (list (atoi $n) 1) }}
        {{- $v = $n }}
      {{- end }}
      {{- $lines = append $lines (printf "worker_processes %s;" $v) }}
    {{- else if eq $wpKind "int" }}
      {{- $n := $wp.value }}
      {{- $_ := include "base.int.range" (list (atoi $n) 1) }}
      {{- $lines = append $lines (printf "worker_processes %s;" $n) }}
    {{- else if ne $wpKind "invalid" }}
      {{- fail "[nginx-config.main] workerProcesses: must be string or integer" }}
    {{- end }}
  {{- end }}
  {{- $rlimit := include "base.scalar.int" (include "base.get" (list $rootCtx "workerRlimitNofile")) }}
  {{- if ne $rlimit "" }}
    {{- $_ := include "base.int.range" (list (atoi $rlimit) 0) }}
    {{- $lines = append $lines (printf "worker_rlimit_nofile %s;" $rlimit) }}
  {{- end }}
  {{- $loadModules := include "base.get" (list $rootCtx "loadModules") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $loadModules) "true" }}
    {{- fail "[nginx-config.main] loadModules: must be array type" }}
  {{- end }}
  {{- range $item := $loadModules }}
    {{- if not (kindIs "string" $item) }}
      {{- fail "[nginx-config.main] loadModules: items must be string type" }}
    {{- end }}
    {{- $v := include "base.string.verify" (list $item $const.NGINX.TOKEN) }}
    {{- $lines = append $lines (printf "load_module %s;" $v) }}
  {{- end }}
  {{- $custom := include "base.get" (list $rootCtx "custom") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $custom) "true" }}
    {{- fail "[nginx-config.main] custom: must be array type" }}
  {{- end }}
  {{- range $item := $custom }}
    {{- if not (kindIs "string" $item) }}
      {{- fail "[nginx-config.main] custom: items must be string type" }}
    {{- end }}
    {{- if ne (trim $item) "" }}
      {{- $lines = append $lines (trim $item) }}
    {{- end }}
  {{- end }}
  {{- join "\n" $lines }}
{{- end }}
