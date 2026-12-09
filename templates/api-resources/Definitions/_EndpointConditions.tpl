{{- /*
  渲染 Kubernetes EndpointConditions 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - ready (boolean, 可选): 缺失或 null 跳过；显式 false 输出 false。
    - serving (boolean, 可选): 缺失或 null 跳过；显式 false 输出 false。
    - terminating (boolean, 可选): 缺失或 null 跳过；显式 false 输出 false。

  边界:
    - 只输出 ready、serving、terminating，不包含 conditions 父键。
    - 非布尔值或非小写 true/false 字符串中断。
    - 入参必须为原生 map。

  入参: 上下文 map，可包含 ready、serving、terminating。

  返回值: EndpointConditions YAML 字段片段；无有效内容时为空字符串。

  示例:
    {{- include "definitions.endpointConditions" (dict "ready" false "serving" true) }}
*/ -}}
{{- define "definitions.endpointConditions" -}}
  {{- /* ready（boolean, 可选）: 缺失或 null 跳过，显式 false 输出 false。 */ -}}
  {{- $_ready := include "base.scalar.bool" (include "base.get" (list . "ready") | trim) }}
  {{- if $_ready }}
    {{- include "base.field" (list "ready" $_ready "base.bool") }}
  {{- end }}

  {{- /* serving（boolean, 可选）: 缺失或 null 跳过，显式 false 输出 false。 */ -}}
  {{- $_serving := include "base.scalar.bool" (include "base.get" (list . "serving") | trim) }}
  {{- if $_serving }}
    {{- include "base.field" (list "serving" $_serving "base.bool") }}
  {{- end }}

  {{- /* terminating（boolean, 可选）: 缺失或 null 跳过，显式 false 输出 false。 */ -}}
  {{- $_terminating := include "base.scalar.bool" (include "base.get" (list . "terminating") | trim) }}
  {{- if $_terminating }}
    {{- include "base.field" (list "terminating" $_terminating "base.bool") }}
  {{- end }}
{{- end }}
