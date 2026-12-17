{{- /*
  渲染 Kubernetes EndpointConditions 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - ready (boolean, 可选): 大小写不敏感归一化为小写布尔值；缺失、null、空字符串或仅空白字符串视为未设置并省略，显式 false 输出 false。
    - serving (boolean, 可选): 同 ready。
    - terminating (boolean, 可选): 同 ready。

  边界:
    - 只输出 ready、serving、terminating，不包含 conditions 父键。
    - 布尔值大小写不敏感，最终输出小写 true/false；非法布尔值或非标量输入中断。
    - null、空字符串与仅空白字符串视为未设置并省略。
    - 入参必须为原生 map。

  入参: 上下文 map，可包含 ready、serving、terminating。

  返回值: EndpointConditions YAML 字段片段；无有效内容时为空字符串。

  示例:
    {{- include "definitions.endpointConditions" (dict "ready" false "serving" true) }}
*/ -}}
{{- define "definitions.endpointConditions" -}}
  {{- /* ready（boolean, 可选）: 大小写不敏感归一化为小写布尔值，空值跳过，显式 false 输出 false。 */ -}}
  {{- $ready := include "base.scalar.bool" (include "base.get" (list . "ready") | trim) }}
  {{- if $ready }}
    {{- include "base.field" (list "ready" $ready "base.bool") }}
  {{- end }}

  {{- /* serving（boolean, 可选）: 同上。 */ -}}
  {{- $serving := include "base.scalar.bool" (include "base.get" (list . "serving") | trim) }}
  {{- if $serving }}
    {{- include "base.field" (list "serving" $serving "base.bool") }}
  {{- end }}

  {{- /* terminating（boolean, 可选）: 同上。 */ -}}
  {{- $terminating := include "base.scalar.bool" (include "base.get" (list . "terminating") | trim) }}
  {{- if $terminating }}
    {{- include "base.field" (list "terminating" $terminating "base.bool") }}
  {{- end }}
{{- end }}
