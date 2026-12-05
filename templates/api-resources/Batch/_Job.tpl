{{- /*
  渲染 Kubernetes batch/v1 Job 资源。

  行为 (按 K8s API 规范字段顺序):
    - apiVersion (string, 必填): 固定渲染为 batch/v1。
    - kind (string, 必填): 固定渲染为 Job。
    - metadata (ObjectMeta, 必填): 委托 definitions.objectMeta 渲染，并校验返回值为非空 YAML map。
    - spec (JobSpec, 必填): 透传当前上下文委托 batch.jobSpec 渲染，并校验返回值为非空 YAML map。

  边界:
    - 固定资源身份并将 _kind 与 _rkind 原地设置为 Job；_rkind 记录顶层资源 kind 供下游身份判定，不输出 status、文档分隔符或其他资源。
    - metadata 的字段内容由 definitions.objectMeta 收口；spec 字段内容由 batch.jobSpec 收口。
    - spec 必填由子模板必填字段与返回非空校验共同保证；本层透传上下文，不解析 spec 键、不合并上下文。

  入参: 可写 map 上下文，包含 definitions.objectMeta 与 batch.jobSpec 所需字段。

  返回值: 包含 apiVersion、kind、metadata 与 spec 的 Job YAML 字符串。

  示例:
    {{- include "batch.job" . }}
*/ -}}
{{- define "batch.job" -}}
  {{- $_ := set . "_rkind" "Job" -}}
  {{- $_ := set . "_kind" "Job" -}}

  {{- /* apiVersion（string）：标识资源使用的版本化 Kubernetes API schema。 */ -}}
  {{- nindent 0 "" -}}apiVersion: "batch/v1"

  {{- /* kind（string）：标识该 REST 资源的类型为 Job。 */ -}}
  {{- nindent 0 "" -}}kind: "Job"

  {{- /* metadata（ObjectMeta）：承载标准 Kubernetes 对象元数据。 */ -}}
  {{- $metadata := include "definitions.objectMeta" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $metadata) "true" }}
    {{- fail "[batch.job] metadata: definitions.objectMeta returned invalid YAML" }}
  {{- end }}
  {{- if empty $metadata }}
    {{- fail "[batch.job] metadata: definitions.objectMeta returned empty output" }}
  {{- end }}
  {{- include "base.field" (list "metadata" $metadata "base.map") }}

  {{- /* spec（JobSpec）：描述 Job 的期望行为；透传当前上下文委托渲染，空输出时中断。 */ -}}
  {{- $spec := include "batch.jobSpec" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $spec) "true" }}
    {{- fail "[batch.job] spec: batch.jobSpec returned invalid YAML" }}
  {{- end }}
  {{- if empty $spec }}
    {{- fail "[batch.job] spec: batch.jobSpec returned empty output" }}
  {{- end }}
  {{- include "base.field" (list "spec" $spec "base.map") }}
{{- end }}
