{{- /*
  渲染 BGPPeerService spec 字段片段。

  行为 (按 CRD schema 字段顺序):
    - ipAddress (string, 必填): BGP Peer IP 地址，缺失、空或仅空白时中断。
    - remoteAs (integer, 必填): BGP Peer Remote AS 号，缺失或非法时中断。
    - remotePort (integer, 可选): 对端端口，空时省略。
    - setMultiHop (boolean, 可选): 是否启用多跳，显式 false 仍输出。

  边界: 只输出 spec 字段片段，不输出 spec 外层键；未知字段忽略；非法类型中断渲染。

  入参: BGPPeerService 上下文 map。

  返回值: BGPPeerServiceSpec 的 YAML 字段片段。

  示例:
    {{- include "loxilb.bgpPeerServiceSpec" (dict "ipAddress" "123.123.123.2" "remoteAs" 65123) }}
*/ -}}
{{- define "loxilb.bgpPeerServiceSpec" -}}
  {{- /* ipAddress（string, 必填）: BGP Peer IP 地址。 */ -}}
  {{- $ipAddress := include "base.string.normalize" (include "base.get" (list . "ipAddress" (dict "required" true))) | trim }}
  {{- if not $ipAddress }}
    {{- fail "[loxilb.bgpPeerServiceSpec] ipAddress: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "ipAddress" $ipAddress "quote") }}

  {{- /* remoteAs（integer, 必填）: BGP Peer Remote AS 号。 */ -}}
  {{- $_remoteAsRaw := include "base.get" (list . "remoteAs" (dict "required" true)) }}
  {{- $_remoteAsText := include "base.scalar.int" $_remoteAsRaw }}
  {{- if eq $_remoteAsText "" }}
    {{- fail "[loxilb.bgpPeerServiceSpec] remoteAs: required field is missing or empty" }}
  {{- end }}
  {{- $remoteAs := int $_remoteAsText }}
  {{- include "base.field" (list "remoteAs" $remoteAs "base.int") }}

  {{- /* remotePort（integer, 可选）: 对端端口。 */ -}}
  {{- $_remotePortRaw := include "base.get" (list . "remotePort") }}
  {{- if $_remotePortRaw }}
    {{- $remotePort := int (include "base.scalar.int" $_remotePortRaw) }}
    {{- include "base.field" (list "remotePort" $remotePort "base.int") }}
  {{- end }}

  {{- /* setMultiHop（boolean, 可选）: 是否启用多跳。 */ -}}
  {{- $setMultiHop := include "base.scalar.bool" (include "base.get" (list . "setMultiHop") | trim) }}
  {{- if $setMultiHop }}
    {{- include "base.field" (list "setMultiHop" $setMultiHop "base.bool") }}
  {{- end }}
{{- end }}
