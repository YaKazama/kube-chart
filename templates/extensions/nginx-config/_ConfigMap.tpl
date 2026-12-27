{{- /*
  渲染包含 nginx 配置文件的 Kubernetes ConfigMap。

  行为: name 必填；files 必填非空 map，键作为 ConfigMap 数据键、值为配置上下文，逐键以 nginx-config.config 渲染；支持 namespace、fullname、labels、annotations、immutable。
  边界: 只输出单个 core/v1 ConfigMap；键校验由 core.configMap 负责。
  入参: map，包含必填 name、files，可选 namespace、fullname、labels、annotations、immutable。
  返回值: ConfigMap YAML 字符串。
  示例: {{- include "nginx-config.configMap" (dict "name" "nginx" "files" (dict "nginx.conf" (dict))) }}
*/ -}}
{{- define "nginx-config.configMap" -}}
  {{- $rootCtx := . }}
  {{- if not (kindIs "map" .) }}
    {{- fail (printf "[nginx-config.configMap] context: expected map type, got '%s'" (kindOf .)) }}
  {{- end }}
  {{- $name := include "base.string.normalize" (include "base.get" (list $rootCtx "name" (dict "required" true))) | trim }}
  {{- if eq $name "" }}
    {{- fail "[nginx-config.configMap] name: required non-empty string" }}
  {{- end }}
  {{- $files := include "base.get" (list $rootCtx "files" (dict "required" true)) | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $files) "true" }}
    {{- fail "[nginx-config.configMap] files: must be map type" }}
  {{- end }}
  {{- if not $files }}
    {{- fail "[nginx-config.configMap] files: required non-empty map" }}
  {{- end }}
  {{- $data := dict }}
  {{- range $key, $value := $files }}
    {{- if not (kindIs "string" $key) }}
      {{- fail "[nginx-config.configMap] files: keys must be string type" }}
    {{- end }}
    {{- if ne (kindOf $value) "map" }}
      {{- fail (printf "[nginx-config.configMap] files.%s: expected map type" $key) }}
    {{- end }}
    {{- $rendered := include "nginx-config.config" $value }}
    {{- $_ := set $data $key $rendered }}
  {{- end }}
  {{- $cm := dict "name" $name "data" $data }}
  {{- $fullname := include "base.string.normalize" (include "base.get" (list $rootCtx "fullname")) | trim }}
  {{- if $fullname }}
    {{- $_ := set $cm "fullname" $fullname }}
  {{- end }}
  {{- $namespace := include "base.string.normalize" (include "base.get" (list $rootCtx "namespace")) | trim }}
  {{- if $namespace }}
    {{- $_ := set $cm "namespace" $namespace }}
  {{- end }}
  {{- $labels := include "base.get" (list $rootCtx "labels") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $labels) "true" }}
    {{- fail "[nginx-config.configMap] labels: must be map type" }}
  {{- end }}
  {{- if $labels }}
    {{- $_ := set $cm "labels" $labels }}
  {{- end }}
  {{- $annotations := include "base.get" (list $rootCtx "annotations") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $annotations) "true" }}
    {{- fail "[nginx-config.configMap] annotations: must be map type" }}
  {{- end }}
  {{- if $annotations }}
    {{- $_ := set $cm "annotations" $annotations }}
  {{- end }}
  {{- $immutable := include "base.scalar.bool" (include "base.get" (list $rootCtx "immutable") | trim) }}
  {{- if ne $immutable "" }}
    {{- if eq $immutable "true" }}
      {{- $_ := set $cm "immutable" true }}
    {{- else }}
      {{- $_ := set $cm "immutable" false }}
    {{- end }}
  {{- end }}
  {{- include "core.configMap" $cm }}
{{- end }}
