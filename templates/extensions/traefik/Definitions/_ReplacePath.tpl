{{- /*
  渲染 ReplacePath 字段片段。

  行为 (按 CRD schema 字段顺序):
    - path (string, 可选): 请求 URL 中用于替换的路径。

  边界:
    - 只输出 ReplacePath 的字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.definitions.replacePath] 前缀；委托 base.* 时保留其自身前缀。

  入参: ReplacePath map。

  返回值: ReplacePath 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.definitions.replacePath" (dict "path" "example") }}
*/ -}}
{{- define "traefik.definitions.replacePath" -}}
  {{- /* path（string, 可选）: 请求 URL 中用于替换的路径。 */ -}}
  {{- $path := include "base.string.normalize" (include "base.get" (list . "path")) | trim }}
  {{- if $path }}
    {{- include "base.field" (list "path" $path) }}
  {{- end }}
{{- end }}
