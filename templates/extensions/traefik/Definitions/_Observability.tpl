{{- /*
  渲染 Observability 字段片段。

  行为 (按 CRD schema 字段顺序):
    - accessLogs (boolean, 可选): 为该路由器启用访问日志。
    - metrics (boolean, 可选): 为该路由器启用指标。
    - traceVerbosity (string, 可选): 该路由器的链路追踪详细级别。
    - tracing (boolean, 可选): 为该路由器启用链路追踪。

  边界:
    - 只输出 Observability 的字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.definitions.observability] 前缀；委托 base.* 时保留其自身前缀。

  入参: Observability map。

  返回值: Observability 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.definitions.observability" (dict "accessLogs" true) }}
*/ -}}
{{- define "traefik.definitions.observability" -}}
  {{- /* accessLogs（boolean, 可选）: 为该路由器启用访问日志。 */ -}}
  {{- $accessLogs := include "base.scalar.bool" (include "base.get" (list . "accessLogs") | trim) }}
  {{- if $accessLogs }}
    {{- include "base.field" (list "accessLogs" $accessLogs "base.bool") }}
  {{- end }}

  {{- /* metrics（boolean, 可选）: 为该路由器启用指标。 */ -}}
  {{- $metrics := include "base.scalar.bool" (include "base.get" (list . "metrics") | trim) }}
  {{- if $metrics }}
    {{- include "base.field" (list "metrics" $metrics "base.bool") }}
  {{- end }}

  {{- /* traceVerbosity（string, 可选）: 该路由器的链路追踪详细级别。 */ -}}
  {{- $traceVerbosityAllows := list "minimal" "detailed" }}
  {{- $traceVerbosity := include "base.string.normalize" (include "base.get" (list . "traceVerbosity")) | trim }}
  {{- if $traceVerbosity }}
    {{- $traceVerbosity = include "base.string.enum" (list $traceVerbosity $traceVerbosityAllows) }}
    {{- include "base.field" (list "traceVerbosity" $traceVerbosity "" $traceVerbosityAllows) }}
  {{- end }}

  {{- /* tracing（boolean, 可选）: 为该路由器启用链路追踪。 */ -}}
  {{- $tracing := include "base.scalar.bool" (include "base.get" (list . "tracing") | trim) }}
  {{- if $tracing }}
    {{- include "base.field" (list "tracing" $tracing "base.bool") }}
  {{- end }}
{{- end }}
