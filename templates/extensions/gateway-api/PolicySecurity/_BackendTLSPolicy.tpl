{{- /*
  渲染 Gateway API v1.7 BackendTLSPolicy 资源。

  行为 (按 K8s API 规范字段顺序):
    - apiVersion (string, 必填): 固定渲染为 gateway.networking.k8s.io/v1。
    - kind (string, 必填): 固定渲染为 BackendTLSPolicy。
    - metadata (ObjectMeta, 必填): 以当前上下文委托 definitions.objectMeta 渲染。
    - spec (BackendTLSPolicySpec, 必填): 以当前上下文透传委托 gateway-api.policySecurity.backendTLSPolicySpec 渲染，Spec 字段与 metadata 字段同层扁平输入。

  边界:
    - 固定资源身份并将 _kind 与 _rkind 原地设置为 BackendTLSPolicy；移除 _pkind，确保 metadata 使用 BackendTLSPolicy 身份；不输出 status、文档分隔符或其他资源。
    - metadata 与 spec 的字段内容由下层模板收口；当前模板校验子模板输出的解析错误与必填空输出，最终 map 类型由 base.map 校验。
    - 本层透传上下文，不解析 spec 键、不合并上下文。

  入参: 可写 map 上下文，包含 ObjectMeta 上下文字段与 BackendTLSPolicySpec 字段。

  返回值: 包含 apiVersion、kind、metadata 与 spec 的 BackendTLSPolicy YAML 字符串。

  示例:
    {{- include "gateway-api.policySecurity.backendTLSPolicy" (dict "name" "backend-tls" "targetRefs" (list "backend/Service/") "validation" "api.example.com@System") }}
*/ -}}
{{- define "gateway-api.policySecurity.backendTLSPolicy" -}}
  {{- /* _rkind / _kind（string）: 固定资源身份；_pkind 为用户数据中的兼容键，委托 metadata 前移除。 */ -}}
  {{- $_ := set . "_kind" "BackendTLSPolicy" -}}
  {{- $_ := set . "_rkind" "BackendTLSPolicy" -}}
  {{- $_ := unset . "_pkind" -}}

  {{- /* apiVersion（string）：标识资源使用的版本化 Kubernetes API schema。 */ -}}
  {{- nindent 0 "" -}}apiVersion: "gateway.networking.k8s.io/v1"

  {{- /* kind（string）：标识该 REST 资源的类型为 BackendTLSPolicy。 */ -}}
  {{- nindent 0 "" -}}kind: "BackendTLSPolicy"

  {{- /* metadata（ObjectMeta）：承载标准 Kubernetes 对象元数据；name 必填且非空。 */ -}}
  {{- $metadata := include "definitions.objectMeta" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $metadata) "true" }}
    {{- fail "[gateway-api.policySecurity.backendTLSPolicy] metadata: definitions.objectMeta returned invalid YAML" }}
  {{- end }}
  {{- if empty $metadata }}
    {{- fail "[gateway-api.policySecurity.backendTLSPolicy] metadata: definitions.objectMeta returned empty output" }}
  {{- end }}
  {{- include "base.field" (list "metadata" $metadata "base.map") }}

  {{- /* spec（BackendTLSPolicySpec，必填）：透传当前上下文委托渲染，空输出时中断。 */ -}}
  {{- $spec := include "gateway-api.policySecurity.backendTLSPolicySpec" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $spec) "true" }}
    {{- fail "[gateway-api.policySecurity.backendTLSPolicy] spec: gateway-api.policySecurity.backendTLSPolicySpec returned invalid YAML" }}
  {{- end }}
  {{- if empty $spec }}
    {{- fail "[gateway-api.policySecurity.backendTLSPolicy] spec: gateway-api.policySecurity.backendTLSPolicySpec returned empty output" }}
  {{- end }}
  {{- include "base.field" (list "spec" $spec "base.map") }}
{{- end }}
