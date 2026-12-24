{{- /*
  渲染 GCP GKE ManagedCertificate 资源。

  行为 (按字段顺序):
    - apiVersion (string, 必填): 固定为 networking.gke.io/v1。
    - kind (string, 必填): 固定为 ManagedCertificate。
    - metadata (ObjectMeta, 必填): 委托 definitions.objectMeta 输出命名空间级资源元数据。
    - spec (ManagedCertificateSpec, 必填): 委托 managedCertificateSpec 输出规格。

  边界: 只输出 apiVersion、kind、metadata、spec；不输出 status；spec 或 metadata 为空、非法 YAML 时中断；输入为扁平 map。

  入参: 可写 map 上下文，包含 ObjectMeta 字段与 ManagedCertificateSpec 字段。

  返回值: ManagedCertificate 的 YAML 资源字符串。

  示例:
    {{- include "gcp.gke.managedCertificate.managedCertificate" (dict "name" "managed-cert" "domains" (list "example.com")) }}
*/ -}}
{{- define "gcp.gke.managedCertificate.managedCertificate" -}}
  {{- /* apiVersion (string, 必填): 固定 API 版本。 */ -}}
  {{- /* kind (string, 必填): 固定资源类型。 */ -}}
  {{- nindent 0 "" -}}apiVersion: "networking.gke.io/v1"
  {{- nindent 0 "" -}}kind: "ManagedCertificate"

  {{- $_ := set . "_kind" "ManagedCertificate" }}
  {{- $_ := set . "_rkind" "ManagedCertificate" }}
  {{- $_ := unset . "_pkind" }}

  {{- /* metadata (ObjectMeta, 必填): 命名空间级资源元数据。 */ -}}
  {{- $metadata := include "definitions.objectMeta" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $metadata) "true" }}
    {{- fail "[gcp.gke.managedCertificate.managedCertificate] metadata: invalid YAML output from definitions.objectMeta" }}
  {{- end }}
  {{- if not (kindIs "map" $metadata) }}
    {{- fail "[gcp.gke.managedCertificate.managedCertificate] metadata: must be object type" }}
  {{- end }}
  {{- if not $metadata }}
    {{- fail "[gcp.gke.managedCertificate.managedCertificate] metadata: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "metadata" $metadata "base.map") }}

  {{- /* spec (ManagedCertificateSpec, 必填): ManagedCertificate 规格。 */ -}}
  {{- $spec := include "gcp.gke.managedCertificate.managedCertificateSpec" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $spec) "true" }}
    {{- fail "[gcp.gke.managedCertificate.managedCertificate] spec: invalid YAML output from gcp.gke.managedCertificate.managedCertificateSpec" }}
  {{- end }}
  {{- if not (kindIs "map" $spec) }}
    {{- fail "[gcp.gke.managedCertificate.managedCertificate] spec: must be object type" }}
  {{- end }}
  {{- if not $spec }}
    {{- fail "[gcp.gke.managedCertificate.managedCertificate] spec: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "spec" $spec "base.map") }}
{{- end }}
