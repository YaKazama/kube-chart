{{- /*
  渲染 Traefik ServersTransportTCP 资源。

  行为 (按 CRD schema 字段顺序):
    - apiVersion (string, 必填): 固定渲染为 traefik.io/v1alpha1。
    - kind (string, 必填): 固定渲染为 ServersTransportTCP。
    - metadata (ObjectMeta, 必填): 以当前上下文委托 definitions.objectMeta 渲染。
    - spec (ServersTransportTCPSpec, 必填): 以当前上下文委托 traefik.tcp.serversTransportTCPSpec 渲染。

  边界:
    - 固定资源身份并将 _kind 与 _rkind 原地设置为 ServersTransportTCP；移除 _pkind；不输出 status、文档分隔符或其他资源。
    - ObjectMeta 字段与 Spec 字段同层扁平输入；metadata 与 spec 的字段内容由下层模板收口。
    - 当前模板校验子模板输出的解析错误与必填空输出；spec 为空时中断。

  入参: 可写 map 上下文，包含 definitions.objectMeta 与 traefik.tcp.serversTransportTCPSpec 所需字段。

  返回值: 包含 apiVersion、kind、metadata 与 spec 的 ServersTransportTCP YAML 字符串。

  示例:
    {{- include "traefik.tcp.serversTransportTCP" . }}
*/ -}}
{{- define "traefik.tcp.serversTransportTCP" -}}
  {{- /* _rkind / _kind（string）: 固定资源身份；_pkind 为兼容键，委托 metadata 前移除。 */ -}}
  {{- $_ := set . "_kind" "ServersTransportTCP" -}}
  {{- $_ := set . "_rkind" "ServersTransportTCP" -}}
  {{- $_ := unset . "_pkind" -}}

  {{- /* apiVersion（string）：标识资源使用的版本化 Kubernetes API schema。 */ -}}
  {{- nindent 0 "" -}}apiVersion: "traefik.io/v1alpha1"

  {{- /* kind（string）：标识该 REST 资源的类型为 ServersTransportTCP。 */ -}}
  {{- nindent 0 "" -}}kind: "ServersTransportTCP"

  {{- /* metadata（ObjectMeta）：承载标准 Kubernetes 对象元数据。 */ -}}
  {{- $metadata := include "definitions.objectMeta" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $metadata) "true" }}
    {{- fail "[traefik.tcp.serversTransportTCP] metadata: definitions.objectMeta returned invalid YAML" }}
  {{- end }}
  {{- if empty $metadata }}
    {{- fail "[traefik.tcp.serversTransportTCP] metadata: definitions.objectMeta returned empty output" }}
  {{- end }}
  {{- include "base.field" (list "metadata" $metadata "base.map") }}

  {{- /* spec（ServersTransportTCPSpec）：期望状态字段片段，委托 traefik.tcp.serversTransportTCPSpec 渲染。 */ -}}
  {{- $spec := include "traefik.tcp.serversTransportTCPSpec" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $spec) "true" }}
    {{- fail "[traefik.tcp.serversTransportTCP] spec: traefik.tcp.serversTransportTCPSpec returned invalid YAML" }}
  {{- end }}
  {{- if empty $spec }}
    {{- fail "[traefik.tcp.serversTransportTCP] spec: traefik.tcp.serversTransportTCPSpec returned empty output" }}
  {{- end }}
  {{- include "base.field" (list "spec" $spec "base.map") }}
{{- end }}
