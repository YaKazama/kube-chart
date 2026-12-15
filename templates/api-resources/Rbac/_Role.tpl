{{- /*
  渲染 Kubernetes rbac.authorization.k8s.io/v1 Role 资源。

  行为 (按 K8s API 规范字段顺序):
    - apiVersion (string, 必填): 固定渲染为 rbac.authorization.k8s.io/v1。
    - kind (string, 必填): 固定渲染为 Role。
    - metadata (ObjectMeta, 必填): 以当前上下文委托 definitions.objectMeta 渲染；输出 namespace。
    - rules (PolicyRule array, 可选): 逐项委托 definitions.policyRule 渲染，空结果丢弃并去重，非空时以列表输出。

  边界:
    - 固定资源身份并将 _kind 与 _rkind 原地设置为 Role；移除 _pkind，确保 metadata 使用 Role 身份；不输出 status、文档分隔符或其他资源。
    - metadata 的字段内容由下层模板收口；当前模板校验其解析错误、必填空输出与 name 存在。
    - rules 非 array、元素非 map、子模板返回非法 YAML 时中断；空结果不输出。
    - 本层透传上下文，不解析 rules 键、不合并上下文。

  入参: 可写 map 上下文，包含 definitions.objectMeta 与 rules 所需字段。

  返回值: 包含 apiVersion、kind、metadata 与 rules 的 Role YAML 字符串。

  示例:
    {{- include "rbac.role" (dict "name" "demo" "namespace" "default" "rules" (list (dict "apiGroups" (list "") "resources" (list "pods") "verbs" (list "get")))) }}
*/ -}}
{{- define "rbac.role" -}}
  {{- $_ := set . "_rkind" "Role" -}}
  {{- $_ := set . "_kind" "Role" -}}
  {{- $_ := unset . "_pkind" -}}

  {{- /* apiVersion（string）：标识资源使用的版本化 Kubernetes API schema。 */ -}}
  {{- nindent 0 "" -}}apiVersion: "rbac.authorization.k8s.io/v1"

  {{- /* kind（string）：标识该 REST 资源的类型为 Role。 */ -}}
  {{- nindent 0 "" -}}kind: "Role"

  {{- /* metadata（ObjectMeta）：承载标准 Kubernetes 对象元数据；name 必填且非空。 */ -}}
  {{- $metadata := include "definitions.objectMeta" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $metadata) "true" }}
    {{- fail "[rbac.role] metadata: definitions.objectMeta returned invalid YAML" }}
  {{- end }}
  {{- if empty $metadata }}
    {{- fail "[rbac.role] metadata: definitions.objectMeta returned empty output" }}
  {{- end }}
  {{- if not (hasKey $metadata "name") }}
    {{- fail "[rbac.role] metadata.name: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "metadata" $metadata "base.map") }}

  {{- /* rules（PolicyRule array, 可选）：逐项委托 definitions.policyRule 渲染，空结果丢弃并按完全相等去重，非空时以列表输出。 */ -}}
  {{- $_rulesParsed := include "base.get" (list . "rules") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_rulesParsed) "true" }}
    {{- fail "[rbac.role] rules: must be array type" }}
  {{- end }}
  {{- $rules := list }}
  {{- range $_item := $_rulesParsed }}
    {{- if not (kindIs "map" $_item) }}
      {{- fail (printf "[rbac.role] rules: each item must be object type, got '%s'" (kindOf $_item)) }}
    {{- end }}
    {{- $_rendered := include "definitions.policyRule" $_item | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail "[rbac.role] rules: definitions.policyRule returned invalid YAML" }}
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
