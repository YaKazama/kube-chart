{{- /*
  渲染 Kubernetes batch/v1 JobTemplateSpec 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - metadata (ObjectMeta, 可选): 设置 _kind 为 JobTemplateSpec 后委托 definitions.objectMeta 渲染，子模板无有效输出时省略。
    - spec (JobSpec, 必填): 委托 batch.jobSpec 渲染，返回空输出时中断。

  边界:
    - 以调用方传入的上下文为根，直接以同一上下文委托子模板；不输出父键、apiVersion、kind、status 或控制字段。
    - 原地设置 _kind 为 JobTemplateSpec；_pkind 不设置、不覆盖、不读取，随上下文原样透传。
    - definitions.objectMeta 由本层完成资源身份设置与空输出省略；batch.jobSpec 当前不可用，本 change 不创建，调用契约固定为当前上下文入参与 JobSpec map 返回。
    - 本模板自身失败消息使用 [definitions.jobTemplateSpec] 前缀；委托子模板时保留其自身前缀。

  入参: 当前上下文，JobTemplateSpec 字段由 base.get 与 batch.jobSpec 解析。

  返回值: 包含 metadata 与 spec 的 JobTemplateSpec YAML 字段片段。

  示例:
    {{- include "definitions.jobTemplateSpec" (dict "labels" (dict "app" "demo")) }}
*/ -}}
{{- define "definitions.jobTemplateSpec" -}}
  {{- $_ := set . "_kind" "JobTemplateSpec" -}}

  {{- /* metadata（ObjectMeta, 可选）: 委托 definitions.objectMeta 渲染，空输出省略。 */ -}}
  {{- $metadata := include "definitions.objectMeta" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $metadata) "true" }}
    {{- fail "[definitions.jobTemplateSpec] metadata: definitions.objectMeta returned invalid YAML" }}
  {{- end }}
  {{- if $metadata }}
    {{- include "base.field" (list "metadata" $metadata "base.map") }}
  {{- end }}

  {{- /* spec（JobSpec, 必填）: 以当前上下文委托 batch.jobSpec 渲染，空输出时中断。 */ -}}
  {{- $spec := include "batch.jobSpec" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $spec) "true" }}
    {{- fail "[definitions.jobTemplateSpec] spec: batch.jobSpec returned invalid YAML" }}
  {{- end }}
  {{- if empty $spec }}
    {{- fail "[definitions.jobTemplateSpec] spec: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "spec" $spec "base.map") }}
{{- end }}
