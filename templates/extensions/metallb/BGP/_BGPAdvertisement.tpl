{{- /*
  渲染 MetalLB BGPAdvertisement 资源。

  行为 (按 MetalLB API 文档字段顺序):
    - apiVersion (string, 必填): 固定渲染为 metallb.io/v1beta1。
    - kind (string, 必填): 固定渲染为 BGPAdvertisement。
    - metadata (ObjectMeta, 必填): 委托 definitions.objectMeta 渲染，并校验返回值为非空 YAML map。
    - spec (BGPAdvertisementSpec, 可选): 委托 metallb.bgp.bgpAdvertisementSpec 渲染；结果为空时不输出该字段。

  边界:
    - 固定资源身份并将 _kind 与 _rkind 原地设置为 BGPAdvertisement；移除用户数据中的 _pkind，不输出 status。
    - metadata 与 spec 的字段内容由下层模板收口；当前模板校验子模板输出的解析错误与必填非空。

  入参: 可写 map 上下文，包含 definitions.objectMeta 与 metallb.bgp.bgpAdvertisementSpec 所需字段。

  返回值: 包含 apiVersion、kind、metadata 及可选 spec 的 BGPAdvertisement YAML 字符串。

  示例:
    {{- include "metallb.bgp.bgpAdvertisement" . }}
*/ -}}
{{- define "metallb.bgp.bgpAdvertisement" -}}
  {{- $_ := set . "_rkind" "BGPAdvertisement" -}}
  {{- $_ := set . "_kind" "BGPAdvertisement" -}}
  {{- $_ := unset . "_pkind" -}}

  {{- /* apiVersion（string）：固定使用 metallb.io/v1beta1。 */ -}}
  {{- nindent 0 "" -}}apiVersion: "metallb.io/v1beta1"

  {{- /* kind（string）：固定资源类型为 BGPAdvertisement。 */ -}}
  {{- nindent 0 "" -}}kind: "BGPAdvertisement"

  {{- /* metadata（ObjectMeta）：承载标准 Kubernetes 对象元数据。 */ -}}
  {{- $metadata := include "definitions.objectMeta" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $metadata) "true" }}
    {{- fail "[metallb.bgp.bgpAdvertisement] metadata: definitions.objectMeta returned invalid YAML" }}
  {{- end }}
  {{- if empty $metadata }}
    {{- fail "[metallb.bgp.bgpAdvertisement] metadata: definitions.objectMeta returned empty output" }}
  {{- end }}
  {{- include "base.field" (list "metadata" $metadata "base.map") }}

  {{- /* spec（BGPAdvertisementSpec）：描述 BGP 通告的地址池、节点、对等体与路径属性。 */ -}}
  {{- $spec := include "metallb.bgp.bgpAdvertisementSpec" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $spec) "true" }}
    {{- fail "[metallb.bgp.bgpAdvertisement] spec: metallb.bgp.bgpAdvertisementSpec returned invalid YAML" }}
  {{- end }}
  {{- if $spec }}
    {{- include "base.field" (list "spec" $spec "base.map") }}
  {{- end }}
{{- end }}
