{{- /*
  渲染 nginx map 块（http / stream 共用）。

  行为: name 与 source 必填变量名，entries 必填非空 map；逐项输出条目；custom 可选。
  边界: 只输出 map 块；空 entries 或非法变量中断。
  入参: map，包含必填 name、source、entries。
  返回值: map 块文本。
  示例: {{- include "nginx-config.definitions.map" (dict "name" "$connection_upgrade" "source" "$http_upgrade" "entries" (dict "default" "upgrade" "''" "close")) }}
*/ -}}
{{- define "nginx-config.definitions.map" -}}
  {{- $rootCtx := . }}
  {{- if not (kindIs "map" .) }}
    {{- fail (printf "[nginx-config.definitions.map] context: expected map type, got '%s'" (kindOf .)) }}
  {{- end }}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $name := include "base.string.normalize" (include "base.get" (list $rootCtx "name" (dict "required" true))) | trim }}
  {{- $source := include "base.string.normalize" (include "base.get" (list $rootCtx "source" (dict "required" true))) | trim }}
  {{- $_ := include "base.string.verify" (list $name $const.NGINX.VARIABLE) }}
  {{- $_ := include "base.string.verify" (list $source $const.NGINX.VARIABLE) }}
  {{- $entries := include "base.get" (list $rootCtx "entries" (dict "required" true)) | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $entries) "true" }}
    {{- fail "[nginx-config.definitions.map] entries: must be map type" }}
  {{- end }}
  {{- if not $entries }}
    {{- fail "[nginx-config.definitions.map] entries: required non-empty map" }}
  {{- end }}
  {{- $lines := list (printf "map %s %s {" $source $name) }}
  {{- range $key, $value := $entries }}
    {{- if not (kindIs "string" $value) }}
      {{- fail (printf "[nginx-config.definitions.map] entries.%v: expected string type, got '%s'" $key (kindOf $value)) }}
    {{- end }}
    {{- $lines = append $lines (printf "    %s %s;" (toString $key) (trim $value)) }}
  {{- end }}
  {{- $custom := include "base.get" (list $rootCtx "custom") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $custom) "true" }}
    {{- fail "[nginx-config.definitions.map] custom: must be array type" }}
  {{- end }}
  {{- range $item := $custom }}
    {{- if not (kindIs "string" $item) }}
      {{- fail "[nginx-config.definitions.map] custom: items must be string type" }}
    {{- end }}
    {{- if ne (trim $item) "" }}
      {{- $lines = append $lines (printf "    %s" (trim $item)) }}
    {{- end }}
  {{- end }}
  {{- $lines = append $lines "}" }}
  {{- join "\n" $lines }}
{{- end }}
