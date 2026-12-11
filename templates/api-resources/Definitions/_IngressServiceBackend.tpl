{{- /*
  渲染 Kubernetes IngressServiceBackend 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - name (string, 必填): 按 YAML 标量语义解码并 trim，缺失或为空时中断；非空时按 RFC1035 校验并以带引号标量输出。
    - port (ServiceBackendPort, 必填): 缺失、null 或空对象时中断；非空时委托 definitions.serviceBackendPort 渲染。

  边界:
    - 只输出 name 与 port，不包含 service 父键、status 或其他字段。
    - name 非 string 标量由 base.string.normalize 中断，不符合 RFC1035 时由 base.rfc 中断。
    - port 非对象时以解析错误中断，空对象由 base.get 必填校验中断。
    - 除 name、port 及其同级别名以外的入参字段静默忽略。

  入参: 上下文 map，可包含以下字段:
    - name (string, 必填)                 被引用 Service 的名称
    - port (ServiceBackendPort, 必填)     被引用 Service 的端口

  返回值: 可嵌入 IngressBackend.service 的 YAML 字段片段。

  示例:
    {{- include "definitions.ingressServiceBackend" (dict "name" "web" "port" (dict "number" 80)) }}
*/ -}}
{{- define "definitions.ingressServiceBackend" -}}
  {{- /* name（string, 必填）: 解码并 trim 后判空，非空时按 RFC1035 校验并以带引号标量输出。 */ -}}
  {{- $name := include "base.string.normalize" (include "base.get" (list . "name" (dict "required" true))) | trim }}
  {{- if not $name }}
    {{- fail "[definitions.ingressServiceBackend] name: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "name" (include "base.rfc" (list $name "1035")) "quote") }}

  {{- /* port（ServiceBackendPort, 必填）: 必填非空对象，委托 definitions.serviceBackendPort 渲染。 */ -}}
  {{- $port := include "base.get" (list . "port" (dict "required" true)) | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $port) "true" }}
    {{- fail "[definitions.ingressServiceBackend] port: must be object type" }}
  {{- end }}
  {{- $portRendered := include "definitions.serviceBackendPort" $port | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $portRendered) "true" }}
    {{- fail "[definitions.ingressServiceBackend] port: definitions.serviceBackendPort returned invalid YAML" }}
  {{- end }}
  {{- include "base.field" (list "port" $portRendered "base.map") }}
{{- end }}
