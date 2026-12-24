{{- /*
  渲染 MetalLB BGPPeer 资源。

  行为 (按 MetalLB API 文档字段顺序):
    - apiVersion (string, 必填): 固定渲染为 metallb.io/v1beta2。
    - kind (string, 必填): 固定渲染为 BGPPeer。
    - metadata (ObjectMeta, 必填): 委托 definitions.objectMeta 渲染，并校验返回值为非空 YAML map。
    - spec (BGPPeerSpec, 可选): 委托 metallb.bgp.bgpPeerSpec 渲染；结果为空时不输出该字段。

  边界:
    - 固定资源身份并将 _kind 与 _rkind 原地设置为 BGPPeer；移除用户数据中的 _pkind，不输出 status。
    - metadata 与 spec 的字段内容由下层模板收口；当前模板校验子模板输出的解析错误与必填非空。

  入参: 可写 map 上下文，包含 definitions.objectMeta 与 metallb.bgp.bgpPeerSpec 所需字段。

  返回值: 包含 apiVersion、kind、metadata 及可选 spec 的 BGPPeer YAML 字符串。

  示例:
    {{- include "metallb.bgp.bgpPeer" . }}
*/ -}}
{{- define "metallb.bgp.bgpPeer" -}}
  {{- $_ := set . "_rkind" "BGPPeer" -}}
  {{- $_ := set . "_kind" "BGPPeer" -}}
  {{- $_ := unset . "_pkind" -}}

  {{- /* apiVersion（string）：固定使用 metallb.io/v1beta2。 */ -}}
  {{- nindent 0 "" -}}apiVersion: "metallb.io/v1beta2"

  {{- /* kind（string）：固定资源类型为 BGPPeer。 */ -}}
  {{- nindent 0 "" -}}kind: "BGPPeer"

  {{- /* metadata（ObjectMeta）：承载标准 Kubernetes 对象元数据。 */ -}}
  {{- $metadata := include "definitions.objectMeta" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $metadata) "true" }}
    {{- fail "[metallb.bgp.bgpPeer] metadata: definitions.objectMeta returned invalid YAML" }}
  {{- end }}
  {{- if empty $metadata }}
    {{- fail "[metallb.bgp.bgpPeer] metadata: definitions.objectMeta returned empty output" }}
  {{- end }}
  {{- include "base.field" (list "metadata" $metadata "base.map") }}

  {{- /* spec（BGPPeerSpec）：描述 BGP 对等体的 ASN、地址、设备与认证配置。 */ -}}
  {{- $spec := include "metallb.bgp.bgpPeerSpec" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $spec) "true" }}
    {{- fail "[metallb.bgp.bgpPeer] spec: metallb.bgp.bgpPeerSpec returned invalid YAML" }}
  {{- end }}
  {{- if $spec }}
    {{- include "base.field" (list "spec" $spec "base.map") }}
  {{- end }}
{{- end }}
