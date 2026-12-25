{{- /*
  渲染 kube-loxilb bgppeer.loxilb.io/v1 BGPPeerService。

  行为:
    - apiVersion (string): 固定渲染为 bgppeer.loxilb.io/v1。
    - kind (string): 固定渲染为 BGPPeerService。
    - metadata (ObjectMeta, 必填): 委托 definitions.objectMeta 渲染。
    - spec (BGPPeerServiceSpec, 必填): 委托 loxilb.bgpPeerServiceSpec 渲染。

  边界:
    - 只输出当前 BGPPeerService，不输出 status、文档分隔符或其他资源。
    - 固定资源身份并将 _kind、_rkind 设置为 BGPPeerService，移除 _pkind；控制键不进入输出。
    - metadata 或 spec 缺失、为空或委托解析失败时中断渲染。
    - 本模板失败消息使用 [loxilb.bgpPeerService] 前缀；委托 base.* 与 definitions.* 时保留其自身前缀。

  入参: 可写 map 上下文，metadata 与 spec 字段位于上下文自身。

  返回值: 单个 bgppeer.loxilb.io/v1 BGPPeerService YAML 字符串。

  示例:
    {{- include "loxilb.bgpPeerService" (dict "name" "bgp-peer-test" "ipAddress" "123.123.123.2" "remoteAs" 65123) }}
*/ -}}
{{- define "loxilb.bgpPeerService" -}}
  {{- $_ := set . "_rkind" "BGPPeerService" -}}
  {{- $_ := set . "_kind" "BGPPeerService" -}}
  {{- $_ := unset . "_pkind" -}}

  {{- /* apiVersion（string）: 固定使用 bgppeer.loxilb.io/v1。 */ -}}
  {{- nindent 0 "" -}}apiVersion: "bgppeer.loxilb.io/v1"

  {{- /* kind（string）: 固定资源类型为 BGPPeerService。 */ -}}
  {{- nindent 0 "" -}}kind: "BGPPeerService"

  {{- /* metadata（ObjectMeta, 必填）: 委托 definitions.objectMeta 渲染。 */ -}}
  {{- $metadata := include "definitions.objectMeta" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $metadata) "true" }}
    {{- fail "[loxilb.bgpPeerService] metadata: definitions.objectMeta returned invalid YAML" }}
  {{- end }}
  {{- if empty $metadata }}
    {{- fail "[loxilb.bgpPeerService] metadata: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "metadata" $metadata "base.map") }}

  {{- /* spec（BGPPeerServiceSpec, 必填）: 委托 loxilb.bgpPeerServiceSpec 渲染。 */ -}}
  {{- $spec := include "loxilb.bgpPeerServiceSpec" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $spec) "true" }}
    {{- fail "[loxilb.bgpPeerService] spec: loxilb.bgpPeerServiceSpec returned invalid YAML" }}
  {{- end }}
  {{- if empty $spec }}
    {{- fail "[loxilb.bgpPeerService] spec: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "spec" $spec "base.map") }}
{{- end }}
