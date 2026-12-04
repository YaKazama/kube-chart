{{- /*
  渲染 Kubernetes apps/v1 StatefulSet 资源。

  行为 (按 K8s API 规范字段顺序):
    - apiVersion (string, 必填): 固定渲染为 apps/v1。
    - kind (string, 必填): 固定渲染为 StatefulSet。
    - metadata (ObjectMeta, 必填): 委托 definitions.objectMeta 渲染，并校验返回值为非空 YAML map。
    - spec (StatefulSetSpec, 必填): 委托 apps.statefulSetSpec 渲染，并校验返回值为非空 YAML map。

  边界:
    - 固定资源身份并将 _kind 与 _rkind 原地设置为 StatefulSet；_rkind 记录顶层资源 kind 供下游身份判定，不输出 status、文档分隔符或其他资源。
    - metadata 与 spec 的字段内容由下层模板收口；当前模板校验子模板输出的解析错误与必填非空，最终 map 类型由 base.map 校验。

  入参: 可写 map 上下文，包含 definitions.objectMeta 与 apps.statefulSetSpec 所需字段。

  返回值: 包含 apiVersion、kind、metadata 与 spec 的 StatefulSet YAML 字符串。

  示例:
    {{- include "apps.statefulSet" . }}
*/ -}}
{{- define "apps.statefulSet" -}}
  {{- $_ := set . "_rkind" "StatefulSet" -}}
  {{- $_ := set . "_kind" "StatefulSet" -}}

  {{- /* apiVersion（string）：标识资源使用的版本化 Kubernetes API schema。 */ -}}
  {{- nindent 0 "" -}}apiVersion: "apps/v1"

  {{- /* kind（string）：标识该 REST 资源的类型为 StatefulSet。 */ -}}
  {{- nindent 0 "" -}}kind: "StatefulSet"

  {{- /* metadata（ObjectMeta）：承载标准 Kubernetes 对象元数据。 */ -}}
  {{- $metadata := include "definitions.objectMeta" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $metadata) "true" }}
    {{- fail "[apps.statefulSet] metadata: definitions.objectMeta returned invalid YAML" }}
  {{- end }}
  {{- if empty $metadata }}
    {{- fail "[apps.statefulSet] metadata: definitions.objectMeta returned empty output" }}
  {{- end }}
  {{- include "base.field" (list "metadata" $metadata "base.map") }}

  {{- /* spec（StatefulSetSpec）：描述 StatefulSet 的期望状态。 */ -}}
  {{- $spec := include "apps.statefulSetSpec" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $spec) "true" }}
    {{- fail "[apps.statefulSet] spec: apps.statefulSetSpec returned invalid YAML" }}
  {{- end }}
  {{- if empty $spec }}
    {{- fail "[apps.statefulSet] spec: apps.statefulSetSpec returned empty output" }}
  {{- end }}
  {{- include "base.field" (list "spec" $spec "base.map") }}
{{- end }}
