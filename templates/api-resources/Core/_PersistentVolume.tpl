{{- /*
  渲染 Kubernetes core/v1 PersistentVolume。

  行为 (按 K8s API 规范字段顺序):
    - apiVersion (string): 固定渲染为 v1。
    - kind (string): 固定渲染为 PersistentVolume。
    - metadata (ObjectMeta): 委托 definitions.objectMeta 渲染并移除 namespace；无有效输出时省略。
    - spec (PersistentVolumeSpec): 透传当前上下文委托 core.persistentVolumeSpec 渲染；无有效输出时省略。

  边界:
    - 只输出当前 PersistentVolume，不输出 status、文档分隔符或其他资源。
    - 固定资源身份并将 _kind 与 _rkind 设置为 PersistentVolume；移除 _pkind，确保 metadata 使用 PersistentVolume 身份。
    - PersistentVolume 为集群级资源，metadata 输出不得包含 namespace。
    - definitions.objectMeta 与 core.persistentVolumeSpec 返回非法 YAML 时中断渲染。
    - core.persistentVolumeSpec 由 Core 层提供，以同一 `.` 渲染 PersistentVolumeSpec 字段片段。

  入参: 可写 map 上下文，包含 definitions.objectMeta 与 core.persistentVolumeSpec 所需字段。

  返回值: 包含 apiVersion、kind、metadata 与 spec 的 PersistentVolume YAML 字符串。

  示例:
    {{- include "core.persistentVolume" . }}
*/ -}}
{{- define "core.persistentVolume" -}}
  {{- /* _rkind / _kind（string）: 固定根上下文资源身份；_pkind 为用户数据中的兼容键，在此移除。 */ -}}
  {{- $_ := set . "_rkind" "PersistentVolume" -}}
  {{- $_ := set . "_kind" "PersistentVolume" -}}
  {{- $_ := unset . "_pkind" -}}

  {{- /* apiVersion（string）: 顶层 PersistentVolume 固定使用 core/v1。 */ -}}
  {{- nindent 0 "" -}}apiVersion: "v1"

  {{- /* kind（string）: 顶层资源类型固定为 PersistentVolume。 */ -}}
  {{- nindent 0 "" -}}kind: "PersistentVolume"

  {{- /* metadata（ObjectMeta）: 委托 definitions.objectMeta 渲染；PersistentVolume 为 cluster-scoped，移除 namespace。 */ -}}
  {{- $metadata := include "definitions.objectMeta" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $metadata) "true" }}
    {{- fail "[core.persistentVolume] metadata: definitions.objectMeta returned invalid YAML" }}
  {{- end }}
  {{- $metadata = omit $metadata "namespace" }}
  {{- if $metadata }}
    {{- include "base.field" (list "metadata" $metadata "base.map") }}
  {{- end }}

  {{- /* spec（PersistentVolumeSpec）: 透传当前上下文委托 core.persistentVolumeSpec 渲染。 */ -}}
  {{- $spec := include "core.persistentVolumeSpec" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $spec) "true" }}
    {{- fail "[core.persistentVolume] spec: core.persistentVolumeSpec returned invalid YAML" }}
  {{- end }}
  {{- if $spec }}
    {{- include "base.field" (list "spec" $spec "base.map") }}
  {{- end }}
{{- end }}
