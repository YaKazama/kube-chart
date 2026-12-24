{{- /*
  渲染 MetalLB L2Advertisement 资源。

  行为 (按 MetalLB API 文档字段顺序):
    - apiVersion (string, 必填): 固定渲染为 metallb.io/v1beta1。
    - kind (string, 必填): 固定渲染为 L2Advertisement。
    - metadata (ObjectMeta, 必填): 委托 definitions.objectMeta 渲染，并校验返回值为非空 YAML map。
    - spec (L2AdvertisementSpec, 可选): 委托 metallb.l2.l2AdvertisementSpec 渲染；结果为空时不输出该字段。

  边界:
    - 固定资源身份并将 _kind 与 _rkind 原地设置为 L2Advertisement；移除用户数据中的 _pkind，不输出 status。
    - metadata 与 spec 的字段内容由下层模板收口；当前模板校验子模板输出的解析错误与必填非空。

  入参: 可写 map 上下文，包含 definitions.objectMeta 与 metallb.l2.l2AdvertisementSpec 所需字段。

  返回值: 包含 apiVersion、kind、metadata 及可选 spec 的 L2Advertisement YAML 字符串。

  示例:
    {{- include "metallb.l2.l2Advertisement" . }}
*/ -}}
{{- define "metallb.l2.l2Advertisement" -}}
  {{- $_ := set . "_rkind" "L2Advertisement" -}}
  {{- $_ := set . "_kind" "L2Advertisement" -}}
  {{- $_ := unset . "_pkind" -}}

  {{- /* apiVersion（string）：固定使用 metallb.io/v1beta1。 */ -}}
  {{- nindent 0 "" -}}apiVersion: "metallb.io/v1beta1"

  {{- /* kind（string）：固定资源类型为 L2Advertisement。 */ -}}
  {{- nindent 0 "" -}}kind: "L2Advertisement"

  {{- /* metadata（ObjectMeta）：承载标准 Kubernetes 对象元数据。 */ -}}
  {{- $metadata := include "definitions.objectMeta" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $metadata) "true" }}
    {{- fail "[metallb.l2.l2Advertisement] metadata: definitions.objectMeta returned invalid YAML" }}
  {{- end }}
  {{- if empty $metadata }}
    {{- fail "[metallb.l2.l2Advertisement] metadata: definitions.objectMeta returned empty output" }}
  {{- end }}
  {{- include "base.field" (list "metadata" $metadata "base.map") }}

  {{- /* spec（L2AdvertisementSpec）：描述 L2 通告的地址池、节点、接口与服务选择范围。 */ -}}
  {{- $spec := include "metallb.l2.l2AdvertisementSpec" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $spec) "true" }}
    {{- fail "[metallb.l2.l2Advertisement] spec: metallb.l2.l2AdvertisementSpec returned invalid YAML" }}
  {{- end }}
  {{- if $spec }}
    {{- include "base.field" (list "spec" $spec "base.map") }}
  {{- end }}
{{- end }}
