{{- /*
  渲染 Plugin 字段片段。

  行为:
    - 插件配置对象：保留全部键与嵌套结构原样渲染。

  边界:
    - 只输出 plugin 字段片段，不输出外层结构；字段不固定，不做字段校验。
    - 非 map 输入中断渲染。
    - 本模板失败消息使用 [traefik.definitions.plugin] 前缀；委托 base.* 时保留其自身前缀。

  入参: Plugin map。

  返回值: Plugin 的 YAML 字段片段；空 map 时为空字符串。

  示例:
    {{- include "traefik.definitions.plugin" (dict "example" (dict "key" "value")) }}
*/ -}}
{{- define "traefik.definitions.plugin" -}}
  {{- if not (kindIs "map" .) }}
    {{- fail (printf "[traefik.definitions.plugin] value: must be object type, got '%s'" (kindOf .)) }}
  {{- end }}
  {{- if . }}
    {{- include "base.map" . }}
  {{- end }}
{{- end }}
