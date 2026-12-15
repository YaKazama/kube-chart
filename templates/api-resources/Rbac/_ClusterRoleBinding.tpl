{{- /*
  渲染 Kubernetes rbac.authorization.k8s.io/v1 ClusterRoleBinding 资源。

  行为 (按 K8s API 规范字段顺序):
    - apiVersion (string, 必填): 固定渲染为 rbac.authorization.k8s.io/v1。
    - kind (string, 必填): 固定渲染为 ClusterRoleBinding。
    - metadata (ObjectMeta, 必填): 以当前上下文委托 definitions.objectMeta 渲染；ClusterRoleBinding 为 cluster-scoped，不输出 namespace。
    - roleRef (RoleRef, 必填): 非空 map 委托 definitions.roleRef 渲染。
    - subjects (Subject array, 可选): 逐项委托 old.subject 渲染，空结果丢弃并去重，非空时以列表输出。

  边界:
    - 固定资源身份并将 _kind 与 _rkind 原地设置为 ClusterRoleBinding；移除 _pkind，确保 metadata 使用 ClusterRoleBinding 身份；不输出 status、文档分隔符或其他资源。
    - metadata 的字段内容由下层模板收口；当前模板校验其解析错误、必填空输出与 name 存在。
    - roleRef 缺失、null、空 map 或非 map 时中断；subjects 非 array、元素非 map、子模板返回非法 YAML 时中断；空结果不输出。
    - 本层透传上下文，不解析 roleRef 或 subjects 键、不合并上下文。

  入参: 可写 map 上下文，包含 definitions.objectMeta、roleRef 与 subjects 所需字段。

  返回值: 包含 apiVersion、kind、metadata、roleRef 与 subjects 的 ClusterRoleBinding YAML 字符串。

  示例:
    {{- include "rbac.clusterRoleBinding" (dict "name" "demo" "roleRef" (dict "apiGroup" "rbac.authorization.k8s.io" "kind" "ClusterRole" "name" "view")) }}
*/ -}}
{{- define "rbac.clusterRoleBinding" -}}
  {{- $_ := set . "_rkind" "ClusterRoleBinding" -}}
  {{- $_ := set . "_kind" "ClusterRoleBinding" -}}
  {{- $_ := unset . "_pkind" -}}

  {{- /* apiVersion（string）：标识资源使用的版本化 Kubernetes API schema。 */ -}}
  {{- nindent 0 "" -}}apiVersion: "rbac.authorization.k8s.io/v1"

  {{- /* kind（string）：标识该 REST 资源的类型为 ClusterRoleBinding。 */ -}}
  {{- nindent 0 "" -}}kind: "ClusterRoleBinding"

  {{- /* metadata（ObjectMeta）：承载标准 Kubernetes 对象元数据；ClusterRoleBinding 为 cluster-scoped，不输出 namespace。 */ -}}
  {{- $metadata := include "definitions.objectMeta" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $metadata) "true" }}
    {{- fail "[rbac.clusterRoleBinding] metadata: definitions.objectMeta returned invalid YAML" }}
  {{- end }}
  {{- if empty $metadata }}
    {{- fail "[rbac.clusterRoleBinding] metadata: definitions.objectMeta returned empty output" }}
  {{- end }}
  {{- if not (hasKey $metadata "name") }}
    {{- fail "[rbac.clusterRoleBinding] metadata.name: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "metadata" $metadata "base.map") }}

  {{- /* roleRef（RoleRef, 必填）：必填非空 map，委托 definitions.roleRef 渲染。 */ -}}
  {{- $roleRef := include "base.get" (list . "roleRef" (dict "required" true)) | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $roleRef) "true" }}
    {{- fail "[rbac.clusterRoleBinding] roleRef: must be map type" }}
  {{- end }}
  {{- $roleRefRendered := include "definitions.roleRef" $roleRef | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $roleRefRendered) "true" }}
    {{- fail "[rbac.clusterRoleBinding] roleRef: definitions.roleRef returned invalid YAML" }}
  {{- end }}
  {{- include "base.field" (list "roleRef" $roleRefRendered "base.map") }}

  {{- /* subjects（Subject array, 可选）：逐项委托 old.subject 渲染，空结果丢弃并按完全相等去重，非空时以列表输出。 */ -}}
  {{- $_subjectsParsed := include "base.get" (list . "subjects") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_subjectsParsed) "true" }}
    {{- fail "[rbac.clusterRoleBinding] subjects: must be array type" }}
  {{- end }}
  {{- $subjects := list }}
  {{- range $_item := $_subjectsParsed }}
    {{- if not (kindIs "map" $_item) }}
      {{- fail (printf "[rbac.clusterRoleBinding] subjects: each item must be object type, got '%s'" (kindOf $_item)) }}
    {{- end }}
    {{- $_rendered := include "old.subject" $_item | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail "[rbac.clusterRoleBinding] subjects: old.subject returned invalid YAML" }}
    {{- end }}
    {{- if $_rendered }}
      {{- $subjects = mustAppend $subjects $_rendered }}
    {{- end }}
  {{- end }}
  {{- $subjects = mustUniq $subjects }}
  {{- if $subjects }}
    {{- include "base.field" (list "subjects" $subjects "base.slice") }}
  {{- end }}
{{- end }}
