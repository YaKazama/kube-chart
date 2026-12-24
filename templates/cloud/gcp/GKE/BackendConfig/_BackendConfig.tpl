{{- /*
  渲染 GCP GKE BackendConfig 资源。

  行为 (按字段顺序):
    - apiVersion (string, 必填): 固定为 cloud.google.com/v1。
    - kind (string, 必填): 固定为 BackendConfig。
    - metadata (ObjectMeta, 必填): 委托 definitions.objectMeta 输出命名空间级资源元数据。
    - spec (BackendConfigSpec, 必填): 委托 backendConfigSpec 输出规格。

  边界: 只输出 apiVersion、kind、metadata、spec；不输出 status；spec 或 metadata 为空、非法 YAML 时中断；输入为扁平 map。

  入参: 可写 map 上下文，包含 ObjectMeta 字段与 BackendConfigSpec 字段。

  返回值: BackendConfig 的 YAML 资源字符串。

  示例:
    {{- include "gcp.gke.backendConfig.backendConfig" (dict "name" "my-backendconfig" "timeoutSec" 40) }}
*/ -}}
{{- define "gcp.gke.backendConfig.backendConfig" -}}
  {{- /* apiVersion (string, 必填): 固定 API 版本。 */ -}}
  {{- /* kind (string, 必填): 固定资源类型。 */ -}}
  {{- nindent 0 "" -}}apiVersion: "cloud.google.com/v1"
  {{- nindent 0 "" -}}kind: "BackendConfig"

  {{- $_ := set . "_kind" "BackendConfig" }}
  {{- $_ := set . "_rkind" "BackendConfig" }}
  {{- $_ := unset . "_pkind" }}

  {{- /* metadata (ObjectMeta, 必填): 命名空间级资源元数据。 */ -}}
  {{- $metadata := include "definitions.objectMeta" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $metadata) "true" }}
    {{- fail "[gcp.gke.backendConfig.backendConfig] metadata: invalid YAML output from definitions.objectMeta" }}
  {{- end }}
  {{- if not (kindIs "map" $metadata) }}
    {{- fail "[gcp.gke.backendConfig.backendConfig] metadata: must be object type" }}
  {{- end }}
  {{- if not $metadata }}
    {{- fail "[gcp.gke.backendConfig.backendConfig] metadata: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "metadata" $metadata "base.map") }}

  {{- /* spec (BackendConfigSpec, 必填): BackendConfig 规格。 */ -}}
  {{- $spec := include "gcp.gke.backendConfig.backendConfigSpec" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $spec) "true" }}
    {{- fail "[gcp.gke.backendConfig.backendConfig] spec: invalid YAML output from gcp.gke.backendConfig.backendConfigSpec" }}
  {{- end }}
  {{- if not (kindIs "map" $spec) }}
    {{- fail "[gcp.gke.backendConfig.backendConfig] spec: must be object type" }}
  {{- end }}
  {{- if not $spec }}
    {{- fail "[gcp.gke.backendConfig.backendConfig] spec: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "spec" $spec "base.map") }}
{{- end }}
