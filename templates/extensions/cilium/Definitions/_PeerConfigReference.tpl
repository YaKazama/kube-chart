{{- /*
  渲染 Cilium PeerConfigReference 字段片段。

  行为:
    - name (string, 必填): 引用的 CiliumBGPPeerConfig 名称。

  边界:
    - 只输出 PeerConfigReference 字段片段，不输出外层结构；未知字段忽略。
    - name 缺失、为空或非 string 时中断渲染。
    - 本模板失败消息使用 [cilium.definitions.peerConfigReference] 前缀；委托 base.* 时保留其自身前缀。

  入参: PeerConfigReference map。

  返回值: PeerConfigReference 的 YAML 字段片段。

  示例:
    {{- include "cilium.definitions.peerConfigReference" (dict "name" "example-peer-config") }}
*/ -}}
{{- define "cilium.definitions.peerConfigReference" -}}
  {{- /* name（string, 必填）: 引用的 CiliumBGPPeerConfig 名称。 */ -}}
  {{- $name := include "base.string.normalize" (include "base.get" (list . "name" (dict "required" true))) | trim }}
  {{- if not $name }}
    {{- fail "[cilium.definitions.peerConfigReference] name: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "name" $name) }}
{{- end }}
