{{- /*
  渲染 Cilium cilium.io/v2 CiliumBGPPeerConfig。

  行为:
    - apiVersion (string): 固定渲染为 cilium.io/v2。
    - kind (string): 固定渲染为 CiliumBGPPeerConfig。
    - metadata (ObjectMeta, 必填): 委托 definitions.objectMeta 渲染。
    - spec (CiliumBGPPeerConfigSpec, 必填): 委托 cilium.bgpPeerConfigSpec 渲染。

  边界:
    - 只输出当前 CiliumBGPPeerConfig，不输出 status、namespace、文档分隔符或其他资源。
    - 固定资源身份并将 _kind、_rkind 设置为 CiliumBGPPeerConfig，移除 _pkind；控制键不进入输出。
    - metadata 或 spec 缺失、为空或委托解析失败时中断渲染。
    - 本模板失败消息使用 [cilium.bgpPeerConfig] 前缀；委托 base.* 与 definitions.* 时保留其自身前缀。

  入参: 可写 map 上下文，metadata 与 spec 字段位于上下文自身。

  返回值: 单个 cilium.io/v2 CiliumBGPPeerConfig YAML 字符串。

  示例:
    {{- include "cilium.bgpPeerConfig" (dict "name" "example-peer-config" "timers" (dict "holdTimeSeconds" 90 "keepAliveTimeSeconds" 30)) }}
*/ -}}
{{- define "cilium.bgpPeerConfig" -}}
  {{- /* _rkind / _kind（string）: 固定资源身份；_pkind 为用户数据中的兼容键，在此移除。 */ -}}
  {{- $_ := set . "_rkind" "CiliumBGPPeerConfig" -}}
  {{- $_ := set . "_kind" "CiliumBGPPeerConfig" -}}
  {{- $_ := unset . "_pkind" -}}

  {{- /* apiVersion（string）: 固定使用 cilium.io/v2。 */ -}}
  {{- nindent 0 "" -}}apiVersion: "cilium.io/v2"

  {{- /* kind（string）: 固定资源类型为 CiliumBGPPeerConfig。 */ -}}
  {{- nindent 0 "" -}}kind: "CiliumBGPPeerConfig"

  {{- /* metadata（ObjectMeta, 必填）: 委托 definitions.objectMeta 渲染。 */ -}}
  {{- $metadata := include "definitions.objectMeta" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $metadata) "true" }}
    {{- fail "[cilium.bgpPeerConfig] metadata: definitions.objectMeta returned invalid YAML" }}
  {{- end }}
  {{- if empty $metadata }}
    {{- fail "[cilium.bgpPeerConfig] metadata: definitions.objectMeta returned empty output" }}
  {{- end }}
  {{- include "base.field" (list "metadata" $metadata "base.map") }}

  {{- /* spec（CiliumBGPPeerConfigSpec, 必填）: 委托 cilium.bgpPeerConfigSpec 渲染。 */ -}}
  {{- $spec := include "cilium.bgpPeerConfigSpec" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $spec) "true" }}
    {{- fail "[cilium.bgpPeerConfig] spec: cilium.bgpPeerConfigSpec returned invalid YAML" }}
  {{- end }}
  {{- if empty $spec }}
    {{- fail "[cilium.bgpPeerConfig] spec: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "spec" $spec "base.map") }}
{{- end }}
