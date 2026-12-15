{{- /*
  渲染 Kubernetes rbac.authorization.k8s.io/v1 ClusterRole 资源。

  行为 (按 K8s API 规范字段顺序):
    - apiVersion (string, 必填): 固定渲染为 rbac.authorization.k8s.io/v1。
    - kind (string, 必填): 固定渲染为 ClusterRole。
    - aggregationRule (AggregationRule, 可选): 非空 map 委托 definitions.aggregationRule 渲染，结果为空时不输出。
    - metadata (ObjectMeta, 必填): 以当前上下文委托 definitions.objectMeta 渲染；ClusterRole 为 cluster-scoped，不输出 namespace。
    - rules (PolicyRule array, 可选): 逐项委托 definitions.policyRule 渲染，空结果丢弃并去重，非空时以列表输出。

  边界:
    - 固定资源身份并将 _kind 与 _rkind 原地设置为 ClusterRole；移除 _pkind，确保 metadata 使用 ClusterRole 身份；不输出 status、文档分隔符或其他资源。
    - metadata 的字段内容由下层模板收口；当前模板校验其解析错误、必填空输出与 name 存在。
    - aggregationRule 非 map 时中断；委托结果为空时省略该字段。rules 非 array、元素非 map、子模板返回非法 YAML 时中断；空结果不输出。
    - 本层透传上下文，不解析 aggregationRule 或 rules 键、不合并上下文。

  入参: 可写 map 上下文，包含 definitions.objectMeta、aggregationRule 与 rules 所需字段。

  返回值: 包含 apiVersion、kind、aggregationRule、metadata 与 rules 的 ClusterRole YAML 字符串。

  示例:
    {{- include "rbac.clusterRole" (dict "name" "demo" "rules" (list (dict "apiGroups" (list "") "resources" (list "pods") "verbs" (list "get")))) }}
*/ -}}
{{- define "rbac.clusterRole" -}}
  {{- $_ := set . "_rkind" "ClusterRole" -}}
  {{- $_ := set . "_kind" "ClusterRole" -}}
  {{- $_ := unset . "_pkind" -}}

  {{- /* apiVersion（string）：标识资源使用的版本化 Kubernetes API schema。 */ -}}
  {{- nindent 0 "" -}}apiVersion: "rbac.authorization.k8s.io/v1"

  {{- /* kind（string）：标识该 REST 资源的类型为 ClusterRole。 */ -}}
  {{- nindent 0 "" -}}kind: "ClusterRole"

  {{- /* aggregationRule（AggregationRule, 可选）：非空 map 委托 definitions.aggregationRule 渲染，结果为空时不输出该字段。 */ -}}
  {{- $_aggregationRule := include "base.get" (list . "aggregationRule") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_aggregationRule) "true" }}
    {{- fail "[rbac.clusterRole] aggregationRule: must be map type" }}
  {{- end }}
  {{- if $_aggregationRule }}
    {{- $_rendered := include "definitions.aggregationRule" $_aggregationRule | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail "[rbac.clusterRole] aggregationRule: definitions.aggregationRule returned invalid YAML" }}
    {{- end }}
    {{- if $_rendered }}
      {{- include "base.field" (list "aggregationRule" $_rendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* metadata（ObjectMeta）：承载标准 Kubernetes 对象元数据；ClusterRole 为 cluster-scoped，不输出 namespace。 */ -}}
  {{- $metadata := include "definitions.objectMeta" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $metadata) "true" }}
    {{- fail "[rbac.clusterRole] metadata: definitions.objectMeta returned invalid YAML" }}
  {{- end }}
  {{- if empty $metadata }}
    {{- fail "[rbac.clusterRole] metadata: definitions.objectMeta returned empty output" }}
  {{- end }}
  {{- if not (hasKey $metadata "name") }}
    {{- fail "[rbac.clusterRole] metadata.name: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "metadata" $metadata "base.map") }}

  {{- /* rules（PolicyRule array, 可选）：逐项委托 definitions.policyRule 渲染，空结果丢弃并按完全相等去重，非空时以列表输出。 */ -}}
  {{- $_rulesParsed := include "base.get" (list . "rules") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_rulesParsed) "true" }}
    {{- fail "[rbac.clusterRole] rules: must be array type" }}
  {{- end }}
  {{- $rules := list }}
  {{- range $_item := $_rulesParsed }}
    {{- if not (kindIs "map" $_item) }}
      {{- fail (printf "[rbac.clusterRole] rules: each item must be object type, got '%s'" (kindOf $_item)) }}
    {{- end }}
    {{- $_rendered := include "definitions.policyRule" $_item | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail "[rbac.clusterRole] rules: definitions.policyRule returned invalid YAML" }}
    {{- end }}
    {{- if $_rendered }}
      {{- $rules = mustAppend $rules $_rendered }}
    {{- end }}
  {{- end }}
  {{- $rules = mustUniq $rules }}
  {{- if $rules }}
    {{- include "base.field" (list "rules" $rules "base.slice") }}
  {{- end }}
{{- end }}
