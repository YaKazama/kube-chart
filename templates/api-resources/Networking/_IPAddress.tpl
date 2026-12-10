{{- /*
  渲染 Kubernetes networking.k8s.io/v1 IPAddress 资源。

  行为 (按 K8s API 规范字段顺序):
    - apiVersion (string, 必填): 固定渲染为 networking.k8s.io/v1。
    - kind (string, 必填): 固定渲染为 IPAddress。
    - metadata (ObjectMeta, 必填): 以当前上下文委托 definitions.objectMeta 渲染；IPAddress 身份下名称使用 ip 模式且不输出 namespace。
    - spec (IPAddressSpec, 必填): 以当前上下文委托 networking.ipAddressSpec 渲染。

  边界:
    - 固定资源身份并将 _kind 与 _rkind 原地设置为 IPAddress；移除 _pkind，确保 metadata 使用 IPAddress 身份；不输出 status、文档分隔符或其他资源。
    - metadata 与 spec 的字段内容由下层模板收口；当前模板校验子模板输出的解析错误与必填空输出，最终 map 类型由 base.map 校验。
    - 本层透传上下文，不解析 spec 键、不合并上下文。

  入参: 可写 map 上下文，包含 definitions.objectMeta 与 networking.ipAddressSpec 所需字段。

  返回值: 包含 apiVersion、kind、metadata 与 spec 的 IPAddress YAML 字符串。

  示例:
    {{- include "networking.ipAddress" (dict "name" "192.0.2.10" "parentRef" "/services//web") }}
*/ -}}
{{- define "networking.ipAddress" -}}
  {{- $_ := set . "_rkind" "IPAddress" -}}
  {{- $_ := set . "_kind" "IPAddress" -}}
  {{- $_ := unset . "_pkind" -}}

  {{- /* apiVersion（string）：标识资源使用的版本化 Kubernetes API schema。 */ -}}
  {{- nindent 0 "" -}}apiVersion: "networking.k8s.io/v1"

  {{- /* kind（string）：标识该 REST 资源的类型为 IPAddress。 */ -}}
  {{- nindent 0 "" -}}kind: "IPAddress"

  {{- /* metadata（ObjectMeta）：承载标准 Kubernetes 对象元数据；IPAddress 为 cluster-scoped，不输出 namespace。 */ -}}
  {{- $metadata := include "definitions.objectMeta" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $metadata) "true" }}
    {{- fail "[networking.ipAddress] metadata: definitions.objectMeta returned invalid YAML" }}
  {{- end }}
  {{- if empty $metadata }}
    {{- fail "[networking.ipAddress] metadata: definitions.objectMeta returned empty output" }}
  {{- end }}
  {{- if not (hasKey $metadata "name") }}
    {{- fail "[networking.ipAddress] metadata.name: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "metadata" $metadata "base.map") }}

  {{- /* spec（IPAddressSpec）：描述 IPAddress 的父级引用；透传当前上下文委托渲染，空输出时中断。 */ -}}
  {{- $spec := include "networking.ipAddressSpec" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $spec) "true" }}
    {{- fail "[networking.ipAddress] spec: networking.ipAddressSpec returned invalid YAML" }}
  {{- end }}
  {{- if empty $spec }}
    {{- fail "[networking.ipAddress] spec: networking.ipAddressSpec returned empty output" }}
  {{- end }}
  {{- include "base.field" (list "spec" $spec "base.map") }}
{{- end }}
