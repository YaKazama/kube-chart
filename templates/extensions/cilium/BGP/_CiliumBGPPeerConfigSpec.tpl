{{- /*
  渲染 CiliumBGPPeerConfig spec 字段片段。

  行为 (按 CRD schema 字段顺序):
    - authSecretRef (string, 可选): TCP 认证密码 Secret 名称。
    - ebgpMultihop (integer, 可选): eBGP 多跳 TTL，范围 1–255。
    - families (CiliumBGPFamilyWithAdverts array, 可选): 逐元素委托 cilium.definitions.bgpFamilyWithAdverts。
    - gracefulRestart (CiliumBGPNeighborGracefulRestart, 可选): 委托 cilium.definitions.bgpNeighborGracefulRestart。
    - timers (CiliumBGPTimers, 可选): 委托 cilium.definitions.bgpTimers。
    - transport (CiliumBGPTransport, 可选): 委托 cilium.definitions.bgpTransport。

  边界:
    - 只输出 spec 字段片段，不输出 spec 外层键；无有效字段时输出空字符串。
    - 未知字段忽略；未定义默认值不注入；空集合按未设置省略。
    - 元素类型非法、数值越界或下游解析失败时中断渲染。
    - 本模板失败消息使用 [cilium.bgpPeerConfigSpec] 前缀；委托 base.* 与 cilium.* 时保留其自身前缀。

  入参: CiliumBGPPeerConfig 上下文 map。

  返回值: CiliumBGPPeerConfigSpec 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "cilium.bgpPeerConfigSpec" (dict "timers" (dict "holdTimeSeconds" 90 "keepAliveTimeSeconds" 30)) }}
*/ -}}
{{- define "cilium.bgpPeerConfigSpec" -}}
  {{- /* authSecretRef（string, 可选）: TCP 认证密码 Secret 名称。 */ -}}
  {{- $authSecretRef := include "base.string.normalize" (include "base.get" (list . "authSecretRef")) | trim }}
  {{- if $authSecretRef }}
    {{- include "base.field" (list "authSecretRef" $authSecretRef) }}
  {{- end }}

  {{- /* ebgpMultihop（integer, 可选）: eBGP 多跳 TTL。 */ -}}
  {{- $ebgpMultihop := include "base.scalar.int" (include "base.get" (list . "ebgpMultihop" (dict "allowEmpty" false))) }}
  {{- if ne $ebgpMultihop "" }}
    {{- include "base.field" (list "ebgpMultihop" (int (include "base.int.range" (list (int $ebgpMultihop) 1 255))) "base.int") }}
  {{- end }}

  {{- /* families（CiliumBGPFamilyWithAdverts array, 可选）: 地址族列表。 */ -}}
  {{- $_familiesParsed := include "base.get" (list . "families") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_familiesParsed) "true" }}
    {{- fail "[cilium.bgpPeerConfigSpec] families: must be array type" }}
  {{- end }}
  {{- $families := list }}
  {{- range $index, $_family := $_familiesParsed }}
    {{- if not (kindIs "map" $_family) }}
      {{- fail (printf "[cilium.bgpPeerConfigSpec] families[%d]: must be object type, got '%s'" $index (kindOf $_family)) }}
    {{- end }}
    {{- $_familyParsed := include "cilium.definitions.bgpFamilyWithAdverts" $_family | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_familyParsed) "true" }}
      {{- fail (printf "[cilium.bgpPeerConfigSpec] families[%d]: cilium.definitions.bgpFamilyWithAdverts returned invalid YAML" $index) }}
    {{- end }}
    {{- if empty $_familyParsed }}
      {{- fail (printf "[cilium.bgpPeerConfigSpec] families[%d]: cilium.definitions.bgpFamilyWithAdverts returned empty output" $index) }}
    {{- end }}
    {{- $families = mustAppend $families $_familyParsed }}
  {{- end }}
  {{- if $families }}
    {{- include "base.field" (list "families" $families "base.slice") }}
  {{- end }}

  {{- /* gracefulRestart（CiliumBGPNeighborGracefulRestart, 可选）: graceful restart 配置。 */ -}}
  {{- $_gracefulRestartParsed := include "base.get" (list . "gracefulRestart") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_gracefulRestartParsed) "true" }}
    {{- fail "[cilium.bgpPeerConfigSpec] gracefulRestart: must be object type" }}
  {{- end }}
  {{- if $_gracefulRestartParsed }}
    {{- $_gracefulRestart := include "cilium.definitions.bgpNeighborGracefulRestart" $_gracefulRestartParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_gracefulRestart) "true" }}
      {{- fail "[cilium.bgpPeerConfigSpec] gracefulRestart: cilium.definitions.bgpNeighborGracefulRestart returned invalid YAML" }}
    {{- end }}
    {{- if $_gracefulRestart }}
      {{- include "base.field" (list "gracefulRestart" $_gracefulRestart "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* timers（CiliumBGPTimers, 可选）: 计时器配置。 */ -}}
  {{- $_timersParsed := include "base.get" (list . "timers") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_timersParsed) "true" }}
    {{- fail "[cilium.bgpPeerConfigSpec] timers: must be object type" }}
  {{- end }}
  {{- if $_timersParsed }}
    {{- $_timers := include "cilium.definitions.bgpTimers" $_timersParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_timers) "true" }}
      {{- fail "[cilium.bgpPeerConfigSpec] timers: cilium.definitions.bgpTimers returned invalid YAML" }}
    {{- end }}
    {{- if $_timers }}
      {{- include "base.field" (list "timers" $_timers "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* transport（CiliumBGPTransport, 可选）: 传输层配置。 */ -}}
  {{- $_transportParsed := include "base.get" (list . "transport") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_transportParsed) "true" }}
    {{- fail "[cilium.bgpPeerConfigSpec] transport: must be object type" }}
  {{- end }}
  {{- if $_transportParsed }}
    {{- $_transport := include "cilium.definitions.bgpTransport" $_transportParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_transport) "true" }}
      {{- fail "[cilium.bgpPeerConfigSpec] transport: cilium.definitions.bgpTransport returned invalid YAML" }}
    {{- end }}
    {{- if $_transport }}
      {{- include "base.field" (list "transport" $_transport "base.map") }}
    {{- end }}
  {{- end }}
{{- end }}
