{{- /*
  渲染 Kubernetes certificates.k8s.io ClusterTrustBundle 资源。

  行为 (按 K8s API 规范字段顺序):
    - apiVersion (string, 必填): 按 Kubernetes 版本经 base.apiVersion 从兼容映射选择 certificates.k8s.io 的 API 版本。
    - kind (string, 必填): 固定渲染为 ClusterTrustBundle。
    - metadata (ObjectMeta, 必填): 移除 _pkind 后委托 definitions.objectMeta 渲染，并校验返回值为非空 YAML map；ClusterTrustBundle 身份下不输出 namespace。
    - spec (ClusterTrustBundleSpec, 必填): 透传当前上下文委托 certificates.clusterTrustBundleSpec 渲染，并校验返回值为非空 YAML map。

  边界:
    - 固定资源身份并将 _kind 与 _rkind 原地设置为 ClusterTrustBundle；移除 _pkind，确保 metadata 使用 ClusterTrustBundle 身份；不输出 status、文档分隔符或其他资源。
    - metadata 的字段内容由 definitions.objectMeta 收口；spec 字段内容由 certificates.clusterTrustBundleSpec 收口。
    - signerName 与 metadata.name 的前缀校验由 certificates.clusterTrustBundleSpec 负责。
    - 本层透传上下文，不解析 spec 键、不合并上下文。

  入参: 可写 map 上下文，包含 definitions.objectMeta 与 certificates.clusterTrustBundleSpec 所需字段。

  返回值: 包含 apiVersion、kind、metadata 与 spec 的 ClusterTrustBundle YAML 字符串。

  示例:
    {{- include "certificates.clusterTrustBundle" . }}
*/ -}}
{{- define "certificates.clusterTrustBundle" -}}
  {{- $_ := set . "_rkind" "ClusterTrustBundle" -}}
  {{- $_ := set . "_kind" "ClusterTrustBundle" -}}
  {{- $_ := unset . "_pkind" -}}

  {{- /* apiVersion（string）：标识资源使用的版本化 Kubernetes API schema。 */ -}}
  {{- nindent 0 "" -}}apiVersion: {{ printf "certificates.k8s.io/%s" (include "base.apiVersion" (list .Capabilities (dict "1.37.0" "v1" "0.0" "v1beta1"))) | quote }}

  {{- /* kind（string）：标识该 REST 资源的类型为 ClusterTrustBundle。 */ -}}
  {{- nindent 0 "" -}}kind: "ClusterTrustBundle"

  {{- /* metadata（ObjectMeta）：承载标准 Kubernetes 对象元数据；ClusterTrustBundle 为 cluster-scoped，不输出 namespace。 */ -}}
  {{- $metadata := include "definitions.objectMeta" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $metadata) "true" }}
    {{- fail "[certificates.clusterTrustBundle] metadata: definitions.objectMeta returned invalid YAML" }}
  {{- end }}
  {{- if empty $metadata }}
    {{- fail "[certificates.clusterTrustBundle] metadata: definitions.objectMeta returned empty output" }}
  {{- end }}
  {{- include "base.field" (list "metadata" $metadata "base.map") }}

  {{- /* spec（ClusterTrustBundleSpec）：描述信任锚与可选签名者；透传当前上下文委托渲染，空输出时中断。 */ -}}
  {{- $spec := include "certificates.clusterTrustBundleSpec" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $spec) "true" }}
    {{- fail "[certificates.clusterTrustBundle] spec: certificates.clusterTrustBundleSpec returned invalid YAML" }}
  {{- end }}
  {{- if empty $spec }}
    {{- fail "[certificates.clusterTrustBundle] spec: certificates.clusterTrustBundleSpec returned empty output" }}
  {{- end }}
  {{- include "base.field" (list "spec" $spec "base.map") }}
{{- end }}
