{{- /*
  渲染 Kustomize openapi 字段片段。

  行为: 仅在 path 与 version 中二选一，且必须为非空 string；path 与 version 互斥，均为空或仅含未知键时中断；其他键忽略。
  边界: 只输出 path 或 version 字段片段，不输出外层键；不校验 version 是否为 kustomize 内置版本。
  入参: openapi 字段 map。
  返回值: 可由 fromYaml 解析的 YAML 字段片段；非法配置中断渲染。
  示例: {{- include "kustomize.definitions.openAPI" (dict "path" "schema.json") }}
*/ -}}
{{- define "kustomize.definitions.openAPI" -}}
  {{- $_pathRaw := include "base.get" (list . "path") -}}
  {{- $path := include "base.string.normalize" $_pathRaw | trim -}}
  {{- $_versionRaw := include "base.get" (list . "version") -}}
  {{- $version := include "base.string.normalize" $_versionRaw | trim -}}

  {{- if and $path $version -}}
    {{- fail "[kustomize.definitions.openAPI] path: path and version are mutually exclusive" -}}
  {{- end -}}
  {{- if not (or $path $version) -}}
    {{- fail "[kustomize.definitions.openAPI] openapi: must specify either path or version" -}}
  {{- end -}}

  {{- if $path -}}
    {{- include "base.field" (list "path" $path) -}}
  {{- else -}}
    {{- include "base.field" (list "version" $version) -}}
  {{- end -}}
{{- end }}
