{{- /*
  渲染 Kubernetes certificates.k8s.io PodCertificateRequest 资源。

  行为 (按 K8s API 规范字段顺序):
    - apiVersion (string, 必填): 按 Kubernetes 版本经 base.apiVersion 从兼容映射选择 certificates.k8s.io 的 API 版本。
    - kind (string, 必填): 固定渲染为 PodCertificateRequest。
    - metadata (ObjectMeta, 必填): 移除 _pkind 后委托 definitions.objectMeta 渲染，并校验返回值为非空 YAML map。
    - spec (PodCertificateRequestSpec, 必填): 透传当前上下文委托 certificates.podCertificateRequestSpec 渲染，并校验返回值为非空 YAML map。

  边界:
    - 固定资源身份并将 _kind 与 _rkind 原地设置为 PodCertificateRequest；移除 _pkind，确保 metadata 使用 PodCertificateRequest 身份；不输出 status、pkixPublicKey、proofOfPossession、文档分隔符或其他资源。
    - metadata 的字段内容由 definitions.objectMeta 收口；spec 字段内容由 certificates.podCertificateRequestSpec 收口。
    - spec 必填由子模板必填字段与返回非空校验共同保证；本层透传上下文，不解析 spec 键、不合并上下文。

  入参: 可写 map 上下文，包含 definitions.objectMeta 与 certificates.podCertificateRequestSpec 所需字段。

  返回值: 包含 apiVersion、kind、metadata 与 spec 的 PodCertificateRequest YAML 字符串。

  示例:
    {{- include "certificates.podCertificateRequest" . }}
*/ -}}
{{- define "certificates.podCertificateRequest" -}}
  {{- $_ := set . "_rkind" "PodCertificateRequest" -}}
  {{- $_ := set . "_kind" "PodCertificateRequest" -}}
  {{- $_ := unset . "_pkind" -}}

  {{- /* apiVersion（string）：标识资源使用的版本化 Kubernetes API schema。 */ -}}
  {{- nindent 0 "" -}}apiVersion: {{ printf "certificates.k8s.io/%s" (include "base.apiVersion" (list .Capabilities (dict "1.37.0" "v1" "0.0" "v1beta1"))) | quote }}

  {{- /* kind（string）：标识该 REST 资源的类型为 PodCertificateRequest。 */ -}}
  {{- nindent 0 "" -}}kind: "PodCertificateRequest"

  {{- /* metadata（ObjectMeta）：承载标准 Kubernetes 对象元数据。 */ -}}
  {{- $metadata := include "definitions.objectMeta" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $metadata) "true" }}
    {{- fail "[certificates.podCertificateRequest] metadata: definitions.objectMeta returned invalid YAML" }}
  {{- end }}
  {{- if empty $metadata }}
    {{- fail "[certificates.podCertificateRequest] metadata: definitions.objectMeta returned empty output" }}
  {{- end }}
  {{- include "base.field" (list "metadata" $metadata "base.map") }}

  {{- /* spec（PodCertificateRequestSpec）：描述证书请求；透传当前上下文委托渲染，空输出时中断。 */ -}}
  {{- $spec := include "certificates.podCertificateRequestSpec" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $spec) "true" }}
    {{- fail "[certificates.podCertificateRequest] spec: certificates.podCertificateRequestSpec returned invalid YAML" }}
  {{- end }}
  {{- if empty $spec }}
    {{- fail "[certificates.podCertificateRequest] spec: certificates.podCertificateRequestSpec returned empty output" }}
  {{- end }}
  {{- include "base.field" (list "spec" $spec "base.map") }}
{{- end }}
