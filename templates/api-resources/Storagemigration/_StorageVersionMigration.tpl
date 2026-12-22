{{- /*
  渲染 Kubernetes storagemigration.k8s.io StorageVersionMigration 资源。

  行为 (按 K8s API 规范字段顺序，apiVersion/kind 置前):
    - apiVersion (string, 必填): 按 Kubernetes 版本经 base.apiVersion 从兼容映射选择 storagemigration.k8s.io 的 API 版本。
    - kind (string, 必填): 固定渲染为 StorageVersionMigration。
    - metadata (ObjectMeta, 必填): 以当前上下文委托 definitions.objectMeta 渲染；StorageVersionMigration 为集群级资源，不输出 namespace；校验返回非空合法 map，不额外强制 metadata.name。
    - spec (StorageVersionMigrationSpec, 可选): 以当前上下文委托 storagemigration.storageVersionMigrationSpec 渲染；子模板返回空内容时不渲染 spec。

  边界:
    - 固定资源身份并将 _kind 与 _rkind 原地设置为 StorageVersionMigration；移除 _pkind，确保 metadata 使用 StorageVersionMigration 身份；不输出 status、文档分隔符或其他资源。
    - metadata 的字段内容由 definitions.objectMeta 收口；spec 的字段内容由 storagemigration.storageVersionMigrationSpec 收口；当前模板校验 metadata 解析错误与非空输出，spec 只校验解析错误并在非空时输出。
    - 本层透传上下文，不解析 spec 键、不合并上下文。
    - 非目标不补写 API 默认值；未定义输入键静默忽略。

  入参: 可写 map 上下文，包含 definitions.objectMeta 与 storagemigration.storageVersionMigrationSpec 所需字段。

  返回值: 包含 apiVersion、kind、metadata 与可选 spec 的 StorageVersionMigration YAML 字符串。

  示例:
    {{- include "storagemigration.storageVersionMigration" (dict "name" "migrate-apps" "resource" (dict "group" "apps" "resource" "deployments")) }}
*/ -}}
{{- define "storagemigration.storageVersionMigration" -}}
  {{- $_ := set . "_rkind" "StorageVersionMigration" -}}
  {{- $_ := set . "_kind" "StorageVersionMigration" -}}
  {{- $_ := unset . "_pkind" -}}

  {{- /* apiVersion（string）：标识资源使用的版本化 Kubernetes API schema。 */ -}}
  {{- nindent 0 "" -}}apiVersion: {{ printf "storagemigration.k8s.io/%s" (include "base.apiVersion" (list .Capabilities (dict "1.37.0" "v1" "0.0" "v1beta1"))) | quote }}

  {{- /* kind（string）：标识该 REST 资源的类型为 StorageVersionMigration。 */ -}}
  {{- nindent 0 "" -}}kind: "StorageVersionMigration"

  {{- /* metadata（ObjectMeta）：承载标准 Kubernetes 对象元数据；StorageVersionMigration 为集群级资源，不输出 namespace；name 允许由 generateName 等机制提供。 */ -}}
  {{- $metadata := include "definitions.objectMeta" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $metadata) "true" }}
    {{- fail "[storagemigration.storageVersionMigration] metadata: definitions.objectMeta returned invalid YAML" }}
  {{- end }}
  {{- if empty $metadata }}
    {{- fail "[storagemigration.storageVersionMigration] metadata: definitions.objectMeta returned empty output" }}
  {{- end }}
  {{- include "base.field" (list "metadata" $metadata "base.map") }}

  {{- /* spec（StorageVersionMigrationSpec）：描述待迁移资源；可选并透传当前上下文委托渲染，子模板空输出时省略。 */ -}}
  {{- $spec := include "storagemigration.storageVersionMigrationSpec" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $spec) "true" }}
    {{- fail "[storagemigration.storageVersionMigration] spec: storagemigration.storageVersionMigrationSpec returned invalid YAML" }}
  {{- end }}
  {{- if $spec }}
    {{- include "base.field" (list "spec" $spec "base.map") }}
  {{- end }}
{{- end }}
