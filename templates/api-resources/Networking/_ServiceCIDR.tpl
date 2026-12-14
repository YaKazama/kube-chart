{{- /*
  渲染 Kubernetes networking.k8s.io/v1 ServiceCIDR 资源。

  行为 (按 K8s API 规范字段顺序):
    - apiVersion (string, 必填): 固定渲染为 networking.k8s.io/v1。
    - kind (string, 必填): 固定渲染为 ServiceCIDR。
    - metadata (ObjectMeta, 必填): 以当前上下文委托 definitions.objectMeta 渲染；ServiceCIDR 为 cluster-scoped，不输出 namespace。
    - spec (ServiceCIDRSpec, 必填): 以当前上下文委托 networking.serviceCIDRSpec 渲染。

  边界:
    - 固定资源身份并将 _kind 与 _rkind 原地设置为 ServiceCIDR；移除 _pkind，确保 metadata 使用 ServiceCIDR 身份；不输出 status、文档分隔符或其他资源。
    - metadata 与 spec 的字段内容由下层模板收口；当前模板校验子模板输出的解析错误与必填空输出，最终 map 类型由 base.map 校验。
    - 本层透传上下文，不解析 spec 键、不合并上下文。

  入参: 可写 map 上下文，包含 definitions.objectMeta 与 networking.serviceCIDRSpec 所需字段。

  返回值: 包含 apiVersion、kind、metadata 与 spec 的 ServiceCIDR YAML 字符串。

  示例:
    {{- include "networking.serviceCIDR" (dict "name" "kubernetes" "cidrs" (list "10.96.0.0/12" "fd00:10:96::/112")) }}
*/ -}}
{{- define "networking.serviceCIDR" -}}
  {{- $_ := set . "_rkind" "ServiceCIDR" -}}
  {{- $_ := set . "_kind" "ServiceCIDR" -}}
  {{- $_ := unset . "_pkind" -}}

  {{- /* apiVersion（string）：标识资源使用的版本化 Kubernetes API schema。 */ -}}
  {{- nindent 0 "" -}}apiVersion: "networking.k8s.io/v1"

  {{- /* kind（string）：标识该 REST 资源的类型为 ServiceCIDR。 */ -}}
  {{- nindent 0 "" -}}kind: "ServiceCIDR"

  {{- /* metadata（ObjectMeta）：承载标准 Kubernetes 对象元数据；ServiceCIDR 为 cluster-scoped，不输出 namespace。 */ -}}
  {{- $metadata := include "definitions.objectMeta" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $metadata) "true" }}
    {{- fail "[networking.serviceCIDR] metadata: definitions.objectMeta returned invalid YAML" }}
  {{- end }}
  {{- if empty $metadata }}
    {{- fail "[networking.serviceCIDR] metadata: definitions.objectMeta returned empty output" }}
  {{- end }}
  {{- if not (hasKey $metadata "name") }}
    {{- fail "[networking.serviceCIDR] metadata.name: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "metadata" $metadata "base.map") }}

  {{- /* spec（ServiceCIDRSpec）：描述服务 ClusterIP 分配使用的 CIDR；透传当前上下文委托渲染，空输出时中断。 */ -}}
  {{- $spec := include "networking.serviceCIDRSpec" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $spec) "true" }}
    {{- fail "[networking.serviceCIDR] spec: networking.serviceCIDRSpec returned invalid YAML" }}
  {{- end }}
  {{- if empty $spec }}
    {{- fail "[networking.serviceCIDR] spec: networking.serviceCIDRSpec returned empty output" }}
  {{- end }}
  {{- include "base.field" (list "spec" $spec "base.map") }}
{{- end }}
