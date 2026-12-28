{{- /*
  渲染 Kubernetes ClientIPConfig 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - timeoutSeconds (integer, 可选): 取值为 1-86400，以 integer 输出；缺失或为空时不输出。

  边界:
    - 只输出 timeoutSeconds，不输出 clientIP 父键、sessionAffinityConfig 或 apiVersion/kind。
    - 上下文为 map 或标量：map 按字段取值；标量直接视为 timeoutSeconds 值。
    - 非整数、越界或无法解析为标量的输入中断渲染。
    - 未列出的入参字段静默忽略。

  入参: ClientIPConfig map，或 timeoutSeconds 标量（整数、整数 string 或整数 float64）。

  返回值: 可嵌入 clientIP 下的 ClientIPConfig YAML 字段片段；无有效内容时为空。

  示例:
    {{- include "definitions.clientIPConfig" (dict "timeoutSeconds" 10800) }}
      // timeoutSeconds: 10800
    {{- include "definitions.clientIPConfig" 10800 }}
      // timeoutSeconds: 10800
*/ -}}
{{- define "definitions.clientIPConfig" -}}
  {{- $timeoutSeconds := "" }}

  {{- /* 上下文分派: map 取 timeoutSeconds 字段，标量直接作为 timeoutSeconds 值。 */ -}}
  {{- if kindIs "map" . }}
    {{- $timeoutSeconds = (include "base.scalar" (include "base.get" (list . "timeoutSeconds" (dict "allowEmpty" false))) | fromYaml).value | trim }}
  {{- else if kindIs "string" . }}
    {{- $timeoutSeconds = (include "base.scalar" . | fromYaml).value | trim }}
  {{- else }}
    {{- $timeoutSeconds = (include "base.scalar" (toString .) | fromYaml).value | trim }}
  {{- end }}

  {{- /* timeoutSeconds（integer, 可选）: 非空时校验 1-86400 后以 integer 输出。 */ -}}
  {{- if $timeoutSeconds }}
    {{- $timeoutSeconds = int (include "base.int" $timeoutSeconds) }}
    {{- $timeoutSeconds = int (include "base.int.range" (list $timeoutSeconds 1 86400)) }}
    {{- include "base.field" (list "timeoutSeconds" $timeoutSeconds "base.int") }}
  {{- end }}
{{- end }}
