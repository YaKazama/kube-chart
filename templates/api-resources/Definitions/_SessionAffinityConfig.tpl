{{- /*
  渲染 Kubernetes SessionAffinityConfig 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - clientIP (ClientIPConfig, 可选): 取值为 map 或标量；标量归一化为 clientIP.timeoutSeconds 后与 map 共用渲染，委托 definitions.clientIPConfig 输出非空时渲染。

  边界:
    - 只输出 clientIP，不输出 sessionAffinityConfig 父键、apiVersion 或 kind。
    - 上下文为 map 或整数简写（含纯数字 string）；其他类型中断。
    - 标量不是整数形态或越界时由 definitions.clientIPConfig 中断。
    - 无有效内容时输出空内容，不中断渲染。
    - 未列出的入参字段静默忽略。

  入参: SessionAffinityConfig map（含 clientIP），或 timeoutSeconds 整数 / 纯数字 string。

  返回值: 可嵌入 spec 下的 SessionAffinityConfig YAML 字段片段；无有效内容时为空。

  示例:
    {{- include "definitions.sessionAffinityConfig" (dict "clientIP" (dict "timeoutSeconds" 10800)) }}
      // clientIP:
      //   timeoutSeconds: 10800
    {{- include "definitions.sessionAffinityConfig" 10800 }}
      // clientIP:
      //   timeoutSeconds: 10800
*/ -}}
{{- define "definitions.sessionAffinityConfig" -}}
  {{- $clientIP := dict }}

  {{- /* 上下文分派: map 取 clientIP 字段；整数/纯数字 string 标量归一为 clientIP.timeoutSeconds。 */ -}}
  {{- if kindIs "map" . }}
    {{- $_clientIPParsed := include "base.get" (list . "clientIP") | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_clientIPParsed) "true" }}
      {{- fail "[definitions.sessionAffinityConfig] clientIP: must be map type" }}
    {{- end }}
    {{- $clientIP = $_clientIPParsed }}

  {{- else if has (kindOf .) (list "string" "int" "int64" "float64") }}
    {{- $clientIP = dict "timeoutSeconds" . }}

  {{- else }}
    {{- fail (printf "[definitions.sessionAffinityConfig] input: must be map or integer type, got '%s'" (kindOf .)) }}
  {{- end }}

  {{- /* clientIP（ClientIPConfig, 可选）: 非空时委托 definitions.clientIPConfig 渲染。 */ -}}
  {{- if $clientIP }}
    {{- $_rendered := include "definitions.clientIPConfig" $clientIP | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail "[definitions.sessionAffinityConfig] clientIP: definitions.clientIPConfig returned invalid YAML" }}
    {{- end }}
    {{- if $_rendered }}
      {{- include "base.field" (list "clientIP" $_rendered "base.map") }}
    {{- end }}
  {{- end }}
{{- end }}
