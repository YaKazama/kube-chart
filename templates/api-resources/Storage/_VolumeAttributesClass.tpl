{{- /*
  渲染 Kubernetes storage.k8s.io/v1 VolumeAttributesClass 资源。

  行为 (按 K8s API 规范字段顺序，apiVersion/kind 置前):
    - apiVersion (string, 必填): 固定渲染为 storage.k8s.io/v1。
    - kind (string, 必填): 固定渲染为 VolumeAttributesClass。
    - driverName (string, 必填): 必填非空并按 YAML 标量语义解码后 trim，不额外校验驱动名格式。
    - metadata (ObjectMeta, 必填): 以当前上下文委托 definitions.objectMeta 渲染；VolumeAttributesClass 为 cluster-scoped，不输出 namespace。
    - parameters (object, 必填): 必填非空 map[string]string；键必须为非空 string（trim 后判空），值必须为 string 且允许空字符串；条目数不超过 512，所有键与值的 UTF-8 字节长度累计不超过 262144。

  边界:
    - 固定资源身份并将 _kind 与 _rkind 原地设置为 VolumeAttributesClass；移除 _pkind，确保 metadata 使用 VolumeAttributesClass 身份；不输出 status、文档分隔符或其他资源。
    - metadata 的字段内容由 definitions.objectMeta 收口；当前模板校验其解析错误与非空输出，最终 map 类型由 base.map 校验。
    - parameters 的键名 trim 仅用于非空校验，输出保持原始键名与值；UTF-8 字节长度按 Go string 字节数累计。
    - 本层透传上下文，不解析嵌套键、不合并上下文。

  入参: 可写 map 上下文，包含 definitions.objectMeta 所需字段以及必填的 driverName 与 parameters。

  返回值: 包含 apiVersion、kind 与生效字段的 VolumeAttributesClass YAML 字符串。

  示例:
    {{- include "storage.volumeAttributesClass" (dict "name" "fast" "driverName" "ebs.csi.aws.com" "parameters" (dict "type" "gp3")) }}
*/ -}}
{{- define "storage.volumeAttributesClass" -}}
  {{- $_ := set . "_rkind" "VolumeAttributesClass" -}}
  {{- $_ := set . "_kind" "VolumeAttributesClass" -}}
  {{- $_ := unset . "_pkind" -}}

  {{- /* apiVersion（string）：标识资源使用的版本化 Kubernetes API schema。 */ -}}
  {{- nindent 0 "" -}}apiVersion: "storage.k8s.io/v1"

  {{- /* kind（string）：标识该 REST 资源的类型为 VolumeAttributesClass。 */ -}}
  {{- nindent 0 "" -}}kind: "VolumeAttributesClass"

  {{- /* driverName（string, 必填）: 必填取值并按 YAML 标量语义解码后 trim，空白时中断；不额外校验驱动名格式。 */ -}}
  {{- $driverName := include "base.string.normalize" (include "base.get" (list . "driverName" (dict "required" true))) | trim }}
  {{- if not $driverName }}
    {{- fail "[storage.volumeAttributesClass] driverName: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "driverName" $driverName "quote") }}

  {{- /* metadata（ObjectMeta）：承载标准 Kubernetes 对象元数据；VolumeAttributesClass 为 cluster-scoped，不输出 namespace。 */ -}}
  {{- $metadata := include "definitions.objectMeta" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $metadata) "true" }}
    {{- fail "[storage.volumeAttributesClass] metadata: definitions.objectMeta returned invalid YAML" }}
  {{- end }}
  {{- if empty $metadata }}
    {{- fail "[storage.volumeAttributesClass] metadata: definitions.objectMeta returned empty output" }}
  {{- end }}
  {{- include "base.field" (list "metadata" $metadata "base.map") }}

  {{- /* parameters（object, 必填）: 必填非空 map[string]string；键 trim 后必须非空，键值必须为 string（值允许空字符串）；条目数不超过 512，键值 UTF-8 字节累计不超过 262144，以 base.map 输出。 */ -}}
  {{- $parameters := include "base.get" (list . "parameters" (dict "required" true)) | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $parameters) "true" }}
    {{- fail "[storage.volumeAttributesClass] parameters: must be object type" }}
  {{- end }}
  {{- if empty $parameters }}
    {{- fail "[storage.volumeAttributesClass] parameters: required field is missing or empty" }}
  {{- end }}
  {{- if gt (len $parameters) 512 }}
    {{- fail (printf "[storage.volumeAttributesClass] parameters: must contain at most 512 entries, got '%d'" (len $parameters)) }}
  {{- end }}
  {{- $_totalBytes := 0 }}
  {{- range $key, $value := $parameters }}
    {{- if not (kindIs "string" $key) }}
      {{- fail (printf "[storage.volumeAttributesClass] parameters: key must be string type, got '%s'" (kindOf $key)) }}
    {{- end }}
    {{- if not (trim $key) }}
      {{- fail "[storage.volumeAttributesClass] parameters: keys must not be empty" }}
    {{- end }}
    {{- if not (kindIs "string" $value) }}
      {{- fail (printf "[storage.volumeAttributesClass] parameters.%s: value must be string type, got '%s'" $key (kindOf $value)) }}
    {{- end }}
    {{- $_totalBytes = add $_totalBytes (len $key) (len $value) }}
  {{- end }}
  {{- if gt $_totalBytes 262144 }}
    {{- fail (printf "[storage.volumeAttributesClass] parameters: cumulative size of keys and values must not exceed 262144 bytes, got '%d'" $_totalBytes) }}
  {{- end }}
  {{- include "base.field" (list "parameters" $parameters "base.map") }}
{{- end }}
