{{- /*
  渲染 MetalLB IPAddressPool 资源。

  行为 (按 MetalLB API 文档字段顺序):
    - apiVersion (string, 必填): 固定渲染为 metallb.io/v1beta1。
    - kind (string, 必填): 固定渲染为 IPAddressPool。
    - metadata (ObjectMeta, 必填): 委托 definitions.objectMeta 渲染，并校验返回值为非空 YAML map。
    - spec (IPAddressPoolSpec, 必填): 委托 metallb.pools.ipAddressPoolSpec 渲染，并校验返回值为非空 YAML map。

  边界:
    - 固定资源身份并将 _kind 与 _rkind 原地设置为 IPAddressPool；移除用户数据中的 _pkind，不输出 status。
    - metadata 与 spec 的字段内容由下层模板收口；当前模板校验子模板输出的解析错误与必填非空，最终 map 类型由 base.map 校验。

  入参: 可写 map 上下文，包含 definitions.objectMeta 与 metallb.pools.ipAddressPoolSpec 所需字段。

  返回值: 包含 apiVersion、kind、metadata 与 spec 的 IPAddressPool YAML 字符串。

  示例:
    {{- include "metallb.pools.ipAddressPool" . }}
*/ -}}
{{- define "metallb.pools.ipAddressPool" -}}
  {{- $_ := set . "_rkind" "IPAddressPool" -}}
  {{- $_ := set . "_kind" "IPAddressPool" -}}
  {{- $_ := unset . "_pkind" -}}

  {{- /* apiVersion（string）：固定使用 metallb.io/v1beta1。 */ -}}
  {{- nindent 0 "" -}}apiVersion: "metallb.io/v1beta1"

  {{- /* kind（string）：固定资源类型为 IPAddressPool。 */ -}}
  {{- nindent 0 "" -}}kind: "IPAddressPool"

  {{- /* metadata（ObjectMeta）：承载标准 Kubernetes 对象元数据。 */ -}}
  {{- $metadata := include "definitions.objectMeta" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $metadata) "true" }}
    {{- fail "[metallb.pools.ipAddressPool] metadata: definitions.objectMeta returned invalid YAML" }}
  {{- end }}
  {{- if empty $metadata }}
    {{- fail "[metallb.pools.ipAddressPool] metadata: definitions.objectMeta returned empty output" }}
  {{- end }}
  {{- include "base.field" (list "metadata" $metadata "base.map") }}

  {{- /* spec（IPAddressPoolSpec）：描述 IP 地址池及其分配约束。 */ -}}
  {{- $spec := include "metallb.pools.ipAddressPoolSpec" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $spec) "true" }}
    {{- fail "[metallb.pools.ipAddressPool] spec: metallb.pools.ipAddressPoolSpec returned invalid YAML" }}
  {{- end }}
  {{- if empty $spec }}
    {{- fail "[metallb.pools.ipAddressPool] spec: metallb.pools.ipAddressPoolSpec returned empty output" }}
  {{- end }}
  {{- include "base.field" (list "spec" $spec "base.map") }}
{{- end }}
