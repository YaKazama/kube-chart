{{- /*
  渲染 ReplacePathRegex 字段片段。

  行为 (按 CRD schema 字段顺序):
    - regex (string, 可选): 用于匹配并捕获请求 URL 路径的正则。
    - replacement (string, 可选): 替换路径格式，可包含捕获变量。

  边界:
    - 只输出 ReplacePathRegex 的字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.definitions.replacePathRegex] 前缀；委托 base.* 时保留其自身前缀。

  入参: ReplacePathRegex map。

  返回值: ReplacePathRegex 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.definitions.replacePathRegex" (dict "regex" "example") }}
*/ -}}
{{- define "traefik.definitions.replacePathRegex" -}}
  {{- /* regex（string, 可选）: 用于匹配并捕获请求 URL 路径的正则。 */ -}}
  {{- $regex := include "base.string.normalize" (include "base.get" (list . "regex")) | trim }}
  {{- if $regex }}
    {{- include "base.field" (list "regex" $regex) }}
  {{- end }}

  {{- /* replacement（string, 可选）: 替换路径格式，可包含捕获变量。 */ -}}
  {{- $replacement := include "base.string.normalize" (include "base.get" (list . "replacement")) | trim }}
  {{- if $replacement }}
    {{- include "base.field" (list "replacement" $replacement) }}
  {{- end }}
{{- end }}
