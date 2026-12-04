{{- /*
  渲染 Kubernetes batch/v1 CronJob 资源。

  行为 (按 K8s API 规范字段顺序):
    - apiVersion (string, 必填): 固定渲染为 batch/v1。
    - kind (string, 必填): 固定渲染为 CronJob。
    - metadata (ObjectMeta, 必填): 委托 definitions.objectMeta 渲染，并校验返回值为非空 YAML map。
    - spec (CronJobSpec, 必填): 透传当前上下文委托 batch.cronJobSpec 渲染，并校验返回值为合法 YAML map。

  边界:
    - 固定资源身份并将 _kind 与 _rkind 原地设置为 CronJob；_rkind 记录顶层资源 kind 供下游身份判定，不输出 status、文档分隔符或其他资源。
    - metadata 的字段内容由 definitions.objectMeta 收口；spec 字段内容由 batch.cronJobSpec 收口。
    - spec 必填由子模板必填字段与返回非空校验共同保证；本层透传上下文，不解析 spec 键、不合并上下文。

  入参: 可写 map 上下文，包含 definitions.objectMeta 与 batch.cronJobSpec 所需字段。

  返回值: 包含 apiVersion、kind、metadata 与 spec 的 CronJob YAML 字符串。

  示例:
    {{- include "batch.cronJob" . }}
*/ -}}
{{- define "batch.cronJob" -}}
  {{- $_ := set . "_rkind" "CronJob" -}}
  {{- $_ := set . "_kind" "CronJob" -}}

  {{- /* apiVersion（string）：标识资源使用的版本化 Kubernetes API schema。 */ -}}
  {{- nindent 0 "" -}}apiVersion: "batch/v1"

  {{- /* kind（string）：标识该 REST 资源的类型为 CronJob。 */ -}}
  {{- nindent 0 "" -}}kind: "CronJob"

  {{- /* metadata（ObjectMeta）：承载标准 Kubernetes 对象元数据。 */ -}}
  {{- $metadata := include "definitions.objectMeta" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $metadata) "true" }}
    {{- fail "[batch.cronJob] metadata: definitions.objectMeta returned invalid YAML" }}
  {{- end }}
  {{- if empty $metadata }}
    {{- fail "[batch.cronJob] metadata: definitions.objectMeta returned empty output" }}
  {{- end }}
  {{- include "base.field" (list "metadata" $metadata "base.map") }}

  {{- /* spec（CronJobSpec）：描述 CronJob 的期望调度与任务模板；透传当前上下文委托渲染，空输出时中断。 */ -}}
  {{- $spec := include "batch.cronJobSpec" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $spec) "true" }}
    {{- fail "[batch.cronJob] spec: batch.cronJobSpec returned invalid YAML" }}
  {{- end }}
  {{- if empty $spec }}
    {{- fail "[batch.cronJob] spec: batch.cronJobSpec returned empty output" }}
  {{- end }}
  {{- include "base.field" (list "spec" $spec "base.map") }}
{{- end }}
