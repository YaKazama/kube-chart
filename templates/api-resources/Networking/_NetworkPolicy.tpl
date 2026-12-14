{{- /*
  渲染 Kubernetes networking.k8s.io/v1 NetworkPolicy 资源。

  行为 (按 K8s API 规范字段顺序):
    - apiVersion (string, 必填): 固定渲染为 networking.k8s.io/v1。
    - kind (string, 必填): 固定渲染为 NetworkPolicy。
    - metadata (ObjectMeta, 必填): 以当前上下文委托 definitions.objectMeta 渲染；输出 namespace。
    - spec (NetworkPolicySpec, 可选): 以当前上下文委托 networking.networkPolicySpec 渲染；子模板无输出时不渲染 spec。

  边界:
    - 固定资源身份并将 _kind 与 _rkind 原地设置为 NetworkPolicy；移除 _pkind，确保 metadata 使用 NetworkPolicy 身份；不输出 status、文档分隔符或其他资源。
    - metadata 的字段内容由下层模板收口；当前模板校验其解析错误与必填空输出。spec 在子模板无输出时不渲染该键，非空时由 base.map 收口类型。
    - 本层透传上下文，不解析 spec 键、不合并上下文。

  入参: 可写 map 上下文，包含 definitions.objectMeta 与 networking.networkPolicySpec 所需字段。

  返回值: 包含 apiVersion、kind、metadata 与 spec 的 NetworkPolicy YAML 字符串。

  示例:
    {{- include "networking.networkPolicy" (dict "name" "demo" "podSelector" (dict) "policyTypes" (list "Ingress")) }}
*/ -}}
{{- define "networking.networkPolicy" -}}
  {{- $_ := set . "_rkind" "NetworkPolicy" -}}
  {{- $_ := set . "_kind" "NetworkPolicy" -}}
  {{- $_ := unset . "_pkind" -}}

  {{- /* apiVersion（string）：标识资源使用的版本化 Kubernetes API schema。 */ -}}
  {{- nindent 0 "" -}}apiVersion: "networking.k8s.io/v1"

  {{- /* kind（string）：标识该 REST 资源的类型为 NetworkPolicy。 */ -}}
  {{- nindent 0 "" -}}kind: "NetworkPolicy"

  {{- /* metadata（ObjectMeta）：承载标准 Kubernetes 对象元数据；name 必填且非空。 */ -}}
  {{- $metadata := include "definitions.objectMeta" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $metadata) "true" }}
    {{- fail "[networking.networkPolicy] metadata: definitions.objectMeta returned invalid YAML" }}
  {{- end }}
  {{- if empty $metadata }}
    {{- fail "[networking.networkPolicy] metadata: definitions.objectMeta returned empty output" }}
  {{- end }}
  {{- if not (hasKey $metadata "name") }}
    {{- fail "[networking.networkPolicy] metadata.name: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "metadata" $metadata "base.map") }}

  {{- /* spec（NetworkPolicySpec）：描述选中 Pod 的入向与出向策略；透传当前上下文委托渲染，子模板无输出时不渲染该键。 */ -}}
  {{- $spec := include "networking.networkPolicySpec" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $spec) "true" }}
    {{- fail "[networking.networkPolicy] spec: networking.networkPolicySpec returned invalid YAML" }}
  {{- end }}
  {{- if $spec }}
    {{- include "base.field" (list "spec" $spec "base.map") }}
  {{- end }}
{{- end }}
