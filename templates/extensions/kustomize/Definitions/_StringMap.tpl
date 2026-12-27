{{- /*
  校验并渲染字符串到字符串的映射字段片段。

  行为: 遍历输入 Map 的每个值，仅接受 string 类型；输入保证为合法 Map。
  边界: 只输出映射字段片段，不输出外层键；不修改入参；非字符串值中断渲染。
  入参: map，键值均为字符串。
  返回值: 可由 fromYaml 解析的 YAML 映射字段片段；空映射返回空对象。
  示例: {{- include "kustomize.definitions.stringMap" (dict "app" "demo") }}
*/ -}}
{{- define "kustomize.definitions.stringMap" -}}
  {{- range $key, $value := . }}
    {{- if not (kindIs "string" $value) }}
      {{- fail (printf "[kustomize.definitions.stringMap] %s: expected string type, got '%s'" $key (kindOf $value)) }}
    {{- end }}
  {{- end }}
  {{- include "base.map" . }}
{{- end }}
