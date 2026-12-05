{{- /*
  渲染 Kubernetes certificates.k8s.io/v1 CertificateSigningRequest 资源。

  行为 (按 K8s API 规范字段顺序):
    - apiVersion (string, 必填): 固定渲染为 certificates.k8s.io/v1。
    - kind (string, 必填): 固定渲染为 CertificateSigningRequest。
    - metadata (ObjectMeta, 必填): 移除 _pkind 后委托 definitions.objectMeta 渲染，并校验返回值为非空 YAML map；CSR 身份下不输出 namespace。
    - spec (CertificateSigningRequestSpec, 必填): 透传当前上下文委托 certificates.certificateSigningRequestSpec 渲染，并校验返回值为非空 YAML map。

  边界:
    - 固定资源身份并将 _kind 与 _rkind 原地设置为 CertificateSigningRequest；移除 _pkind，确保 metadata 使用 CSR 身份；不输出 status、文档分隔符或其他资源。
    - metadata 的字段内容由 definitions.objectMeta 收口；spec 字段内容由 certificates.certificateSigningRequestSpec 收口。
    - spec 必填由子模板必填字段与返回非空校验共同保证；本层透传上下文，不解析 spec 键、不合并上下文。

  入参: 可写 map 上下文，包含 definitions.objectMeta 与 certificates.certificateSigningRequestSpec 所需字段。

  返回值: 包含 apiVersion、kind、metadata 与 spec 的 CertificateSigningRequest YAML 字符串。

  示例:
    {{- include "certificates.certificateSigningRequest" . }}
*/ -}}
{{- define "certificates.certificateSigningRequest" -}}
  {{- $_ := set . "_rkind" "CertificateSigningRequest" -}}
  {{- $_ := set . "_kind" "CertificateSigningRequest" -}}
  {{- $_ := unset . "_pkind" -}}

  {{- /* apiVersion（string）：标识资源使用的版本化 Kubernetes API schema。 */ -}}
  {{- nindent 0 "" -}}apiVersion: "certificates.k8s.io/v1"

  {{- /* kind（string）：标识该 REST 资源的类型为 CertificateSigningRequest。 */ -}}
  {{- nindent 0 "" -}}kind: "CertificateSigningRequest"

  {{- /* metadata（ObjectMeta）：承载标准 Kubernetes 对象元数据；CSR 为 cluster-scoped，不输出 namespace。 */ -}}
  {{- $metadata := include "definitions.objectMeta" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $metadata) "true" }}
    {{- fail "[certificates.certificateSigningRequest] metadata: definitions.objectMeta returned invalid YAML" }}
  {{- end }}
  {{- if empty $metadata }}
    {{- fail "[certificates.certificateSigningRequest] metadata: definitions.objectMeta returned empty output" }}
  {{- end }}
  {{- include "base.field" (list "metadata" $metadata "base.map") }}

  {{- /* spec（CertificateSigningRequestSpec）：描述 CSR 的期望签名请求；透传当前上下文委托渲染，空输出时中断。 */ -}}
  {{- $spec := include "certificates.certificateSigningRequestSpec" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $spec) "true" }}
    {{- fail "[certificates.certificateSigningRequest] spec: certificates.certificateSigningRequestSpec returned invalid YAML" }}
  {{- end }}
  {{- if empty $spec }}
    {{- fail "[certificates.certificateSigningRequest] spec: certificates.certificateSigningRequestSpec returned empty output" }}
  {{- end }}
  {{- include "base.field" (list "spec" $spec "base.map") }}
{{- end }}
