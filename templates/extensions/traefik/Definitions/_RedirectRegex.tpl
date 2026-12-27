{{- /*
  渲染 RedirectRegex 字段片段。

  行为 (按 CRD schema 字段顺序):
    - permanent (boolean, 可选): 重定向是否永久（308）。
    - regex (string, 可选): 用于匹配并捕获请求 URL 元素的正则。
    - replacement (string, 可选): 如何修改 URL 以得到新的目标 URL。

  边界:
    - 只输出 RedirectRegex 的字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.definitions.redirectRegex] 前缀；委托 base.* 时保留其自身前缀。

  入参: RedirectRegex map。

  返回值: RedirectRegex 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.definitions.redirectRegex" (dict "permanent" true) }}
*/ -}}
{{- define "traefik.definitions.redirectRegex" -}}
  {{- /* permanent（boolean, 可选）: 重定向是否永久（308）。 */ -}}
  {{- $permanent := include "base.scalar.bool" (include "base.get" (list . "permanent") | trim) }}
  {{- if $permanent }}
    {{- include "base.field" (list "permanent" $permanent "base.bool") }}
  {{- end }}

  {{- /* regex（string, 可选）: 用于匹配并捕获请求 URL 元素的正则。 */ -}}
  {{- $regex := include "base.string.normalize" (include "base.get" (list . "regex")) | trim }}
  {{- if $regex }}
    {{- include "base.field" (list "regex" $regex) }}
  {{- end }}

  {{- /* replacement（string, 可选）: 如何修改 URL 以得到新的目标 URL。 */ -}}
  {{- $replacement := include "base.string.normalize" (include "base.get" (list . "replacement")) | trim }}
  {{- if $replacement }}
    {{- include "base.field" (list "replacement" $replacement) }}
  {{- end }}
{{- end }}
