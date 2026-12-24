{{- /*
  渲染 CiliumBGPTransport 字段片段。

  行为 (按 CRD schema 字段顺序):
    - peerPort (integer, 可选): 对等体端口，范围 1–65535。
    - sourceInterface (string, 可选): 本地源接口名。

  边界:
    - 只输出 transport 字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - peerPort 越界时中断渲染；本模板失败消息使用 [cilium.definitions.bgpTransport] 前缀；委托 base.* 时保留其自身前缀。

  入参: CiliumBGPTransport map。

  返回值: CiliumBGPTransport 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "cilium.definitions.bgpTransport" (dict "peerPort" 179 "sourceInterface" "eth0") }}
*/ -}}
{{- define "cilium.definitions.bgpTransport" -}}
  {{- /* peerPort（integer, 可选）: 对等体端口，范围 1–65535。 */ -}}
  {{- $peerPort := include "base.scalar.int" (include "base.get" (list . "peerPort" (dict "allowEmpty" false))) }}
  {{- if ne $peerPort "" }}
    {{- include "base.field" (list "peerPort" (include "base.port" $peerPort) "base.int") }}
  {{- end }}

  {{- /* sourceInterface（string, 可选）: 本地源接口名。 */ -}}
  {{- $sourceInterface := include "base.string.normalize" (include "base.get" (list . "sourceInterface")) | trim }}
  {{- if $sourceInterface }}
    {{- include "base.field" (list "sourceInterface" $sourceInterface) }}
  {{- end }}
{{- end }}
