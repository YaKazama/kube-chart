{{- /*
  渲染 Kubernetes policy/v1 PodDisruptionBudget 资源。

  行为 (按 K8s API 规范字段顺序):
    - apiVersion (string, 必填): 固定渲染为 policy/v1。
    - kind (string, 必填): 固定渲染为 PodDisruptionBudget。
    - metadata (ObjectMeta, 必填): 以当前上下文委托 definitions.objectMeta 渲染；输出 namespace。
    - spec (PodDisruptionBudgetSpec, 必填): 以当前上下文委托 policy.podDisruptionBudgetSpec 渲染。

  边界:
    - 固定资源身份并将 _kind 与 _rkind 原地设置为 PodDisruptionBudget；移除 _pkind，确保 metadata 使用 PodDisruptionBudget 身份；不输出 status、文档分隔符或其他资源。
    - metadata 的字段内容由下层模板收口；当前模板校验其解析错误与必填空输出。
    - 预算字段互斥保证 spec 必非空，因此 spec 只校验解析错误后无条件渲染。
    - 本层透传上下文，不解析 spec 键、不合并上下文。

  入参: 可写 map 上下文，包含 definitions.objectMeta 与 policy.podDisruptionBudgetSpec 所需字段。

  返回值: 包含 apiVersion、kind、metadata 与 spec 的 PodDisruptionBudget YAML 字符串。

  示例:
    {{- include "policy.podDisruptionBudget" (dict "name" "demo" "maxUnavailable" 1) }}
*/ -}}
{{- define "policy.podDisruptionBudget" -}}
  {{- $_ := set . "_rkind" "PodDisruptionBudget" -}}
  {{- $_ := set . "_kind" "PodDisruptionBudget" -}}
  {{- $_ := unset . "_pkind" -}}

  {{- /* apiVersion（string）：标识资源使用的版本化 Kubernetes API schema。 */ -}}
  {{- nindent 0 "" -}}apiVersion: "policy/v1"

  {{- /* kind（string）：标识该 REST 资源的类型为 PodDisruptionBudget。 */ -}}
  {{- nindent 0 "" -}}kind: "PodDisruptionBudget"

  {{- /* metadata（ObjectMeta）：承载标准 Kubernetes 对象元数据；name 必填且非空。 */ -}}
  {{- $metadata := include "definitions.objectMeta" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $metadata) "true" }}
    {{- fail "[policy.podDisruptionBudget] metadata: definitions.objectMeta returned invalid YAML" }}
  {{- end }}
  {{- if empty $metadata }}
    {{- fail "[policy.podDisruptionBudget] metadata: definitions.objectMeta returned empty output" }}
  {{- end }}
  {{- if not (hasKey $metadata "name") }}
    {{- fail "[policy.podDisruptionBudget] metadata.name: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "metadata" $metadata "base.map") }}

  {{- /* spec（PodDisruptionBudgetSpec）：描述选中 Pod 的中断预算；透传当前上下文委托渲染。 */ -}}
  {{- $spec := include "policy.podDisruptionBudgetSpec" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $spec) "true" }}
    {{- fail "[policy.podDisruptionBudget] spec: policy.podDisruptionBudgetSpec returned invalid YAML" }}
  {{- end }}
  {{- include "base.field" (list "spec" $spec "base.map") }}
{{- end }}
