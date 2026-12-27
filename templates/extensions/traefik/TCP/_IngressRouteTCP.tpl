{{- /*
  渲染 Traefik IngressRouteTCP 资源。

  行为 (按 CRD schema 字段顺序):
    - apiVersion (string, 必填): 固定渲染为 traefik.io/v1alpha1。
    - kind (string, 必填): 固定渲染为 IngressRouteTCP。
    - metadata (ObjectMeta, 必填): 以当前上下文委托 definitions.objectMeta 渲染。
    - spec (IngressRouteTCPSpec, 必填): 以当前上下文委托 traefik.tcp.ingressRouteTCPSpec 渲染。

  边界:
    - 固定资源身份并将 _kind 与 _rkind 原地设置为 IngressRouteTCP；移除 _pkind；不输出 status、文档分隔符或其他资源。
    - ObjectMeta 字段与 Spec 字段同层扁平输入；metadata 与 spec 的字段内容由下层模板收口。
    - 当前模板校验子模板输出的解析错误与必填空输出；spec 为空时中断。

  入参: 可写 map 上下文，包含 definitions.objectMeta 与 traefik.tcp.ingressRouteTCPSpec 所需字段。

  返回值: 包含 apiVersion、kind、metadata 与 spec 的 IngressRouteTCP YAML 字符串。

  示例:
    {{- include "traefik.tcp.ingressRouteTCP" . }}
*/ -}}
{{- define "traefik.tcp.ingressRouteTCP" -}}
  {{- /* _rkind / _kind（string）: 固定资源身份；_pkind 为兼容键，委托 metadata 前移除。 */ -}}
  {{- $_ := set . "_kind" "IngressRouteTCP" -}}
  {{- $_ := set . "_rkind" "IngressRouteTCP" -}}
  {{- $_ := unset . "_pkind" -}}

  {{- /* apiVersion（string）：标识资源使用的版本化 Kubernetes API schema。 */ -}}
  {{- nindent 0 "" -}}apiVersion: "traefik.io/v1alpha1"

  {{- /* kind（string）：标识该 REST 资源的类型为 IngressRouteTCP。 */ -}}
  {{- nindent 0 "" -}}kind: "IngressRouteTCP"

  {{- /* metadata（ObjectMeta）：承载标准 Kubernetes 对象元数据。 */ -}}
  {{- $metadata := include "definitions.objectMeta" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $metadata) "true" }}
    {{- fail "[traefik.tcp.ingressRouteTCP] metadata: definitions.objectMeta returned invalid YAML" }}
  {{- end }}
  {{- if empty $metadata }}
    {{- fail "[traefik.tcp.ingressRouteTCP] metadata: definitions.objectMeta returned empty output" }}
  {{- end }}
  {{- include "base.field" (list "metadata" $metadata "base.map") }}

  {{- /* spec（IngressRouteTCPSpec）：期望状态字段片段，委托 traefik.tcp.ingressRouteTCPSpec 渲染。 */ -}}
  {{- $spec := include "traefik.tcp.ingressRouteTCPSpec" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $spec) "true" }}
    {{- fail "[traefik.tcp.ingressRouteTCP] spec: traefik.tcp.ingressRouteTCPSpec returned invalid YAML" }}
  {{- end }}
  {{- if empty $spec }}
    {{- fail "[traefik.tcp.ingressRouteTCP] spec: traefik.tcp.ingressRouteTCPSpec returned empty output" }}
  {{- end }}
  {{- include "base.field" (list "spec" $spec "base.map") }}
{{- end }}
