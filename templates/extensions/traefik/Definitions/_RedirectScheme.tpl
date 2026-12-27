{{- /*
  渲染 RedirectScheme 字段片段。

  行为 (按 CRD schema 字段顺序):
    - permanent (boolean, 可选): 重定向是否永久；HTTP GET 请求返回 301，其余返回 308。
    - port (string, 可选): 新 URL 的端口。
    - scheme (string, 可选): 新 URL 的协议。

  边界:
    - 只输出 RedirectScheme 的字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.definitions.redirectScheme] 前缀；委托 base.* 时保留其自身前缀。

  入参: RedirectScheme map。

  返回值: RedirectScheme 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.definitions.redirectScheme" (dict "permanent" true) }}
*/ -}}
{{- define "traefik.definitions.redirectScheme" -}}
  {{- /* permanent（boolean, 可选）: 重定向是否永久；HTTP GET 请求返回 301，其余返回 308。 */ -}}
  {{- $permanent := include "base.scalar.bool" (include "base.get" (list . "permanent") | trim) }}
  {{- if $permanent }}
    {{- include "base.field" (list "permanent" $permanent "base.bool") }}
  {{- end }}

  {{- /* port（string, 可选）: 新 URL 的端口。 */ -}}
  {{- $port := include "base.string.normalize" (include "base.get" (list . "port")) | trim }}
  {{- if $port }}
    {{- include "base.field" (list "port" $port) }}
  {{- end }}

  {{- /* scheme（string, 可选）: 新 URL 的协议。 */ -}}
  {{- $scheme := include "base.string.normalize" (include "base.get" (list . "scheme")) | trim }}
  {{- if $scheme }}
    {{- include "base.field" (list "scheme" $scheme) }}
  {{- end }}
{{- end }}
