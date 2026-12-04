{{- /*
  渲染 Kubernetes apiregistration.k8s.io/v1 APIService 资源。

  行为 (按 K8s API 规范字段顺序):
    - apiVersion (string, 必填): 固定渲染为 apiregistration.k8s.io/v1。
    - kind (string, 必填): 固定渲染为 APIService。
    - metadata (ObjectMeta, 必填): 委托 definitions.objectMeta 渲染，并校验返回值为非空 YAML map。
    - spec (APIServiceSpec, 必填): 以原始上下文委托 apiregistration.apiServiceSpec 渲染，并校验返回值为非空 YAML map。

  边界:
    - 固定资源身份并将 _kind 与 _rkind 原地设置为 APIService；_rkind 记录顶层资源 kind 供下游身份判定，不输出 status、文档分隔符或其他资源。
    - metadata 与 spec 的字段内容由下层模板收口；当前模板校验子模板输出的解析错误与必填非空，最终 map 类型由 base.map 校验。

  入参: 可写 map 上下文，包含 definitions.objectMeta 与 apiregistration.apiServiceSpec 所需字段。

  返回值: 包含 apiVersion、kind、metadata 与 spec 的 APIService YAML 字符串。

  示例:
    {{- include "apiregistration.apiService" (dict "name" "v1beta1.metrics.k8s.io" "group" "metrics.k8s.io" "groupPriorityMinimum" 100 "version" "v1beta1" "versionPriority" 100) }}
*/ -}}
{{- define "apiregistration.apiService" -}}
  {{- $_ := set . "_rkind" "APIService" -}}
  {{- $_ := set . "_kind" "APIService" -}}

  {{- /* apiVersion（string）：标识资源使用的版本化 Kubernetes API schema。 */ -}}
  {{- nindent 0 "" -}}apiVersion: "apiregistration.k8s.io/v1"

  {{- /* kind（string）：标识该 REST 资源的类型为 APIService。 */ -}}
  {{- nindent 0 "" -}}kind: "APIService"

  {{- /* metadata（ObjectMeta）：承载标准 Kubernetes 对象元数据。 */ -}}
  {{- $metadata := include "definitions.objectMeta" . | fromYaml -}}
  {{- if eq (include "base.isFromYamlError" $metadata) "true" }}
    {{- fail "[apiregistration.apiService] metadata: definitions.objectMeta returned invalid YAML" }}
  {{- end }}
  {{- if empty $metadata }}
    {{- fail "[apiregistration.apiService] metadata: definitions.objectMeta returned empty output" }}
  {{- end }}
  {{- include "base.field" (list "metadata" $metadata "base.map") }}

  {{- /* spec（APIServiceSpec）：描述 APIService 的期望行为。 */ -}}
  {{- $spec := include "apiregistration.apiServiceSpec" . | fromYaml -}}
  {{- if eq (include "base.isFromYamlError" $spec) "true" }}
    {{- fail "[apiregistration.apiService] spec: apiregistration.apiServiceSpec returned invalid YAML" }}
  {{- end }}
  {{- if empty $spec }}
    {{- fail "[apiregistration.apiService] spec: apiregistration.apiServiceSpec returned empty output" }}
  {{- end }}
  {{- include "base.field" (list "spec" $spec "base.map") }}
{{- end }}
