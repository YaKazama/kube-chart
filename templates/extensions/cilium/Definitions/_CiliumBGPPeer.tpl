{{- /*
  渲染 CiliumBGPPeer 字段片段。

  行为 (按 CRD schema 字段顺序):
    - name (string, 必填): 实例内对等体唯一标识，长度必须位于 1–255。
    - peerASN (integer, 可选): 对等体 ASN，范围 0–4294967295。
    - peerAddress (string, 可选): IPv4 或 IPv6 地址，允许 IPv6 zone 后缀。
    - peerConfigRef (PeerConfigReference, 可选): 委托 cilium.definitions.peerConfigReference。
    - autoDiscovery (BGPAutoDiscovery, 可选): 委托 cilium.definitions.bgpAutoDiscovery。

  边界:
    - 入参可为原生对象或 peers 抽象 string；抽象 string 按 <name>[@peerConfigRef.name][#peerASN] -> <target> 解析。
    - peerAddress 与 autoDiscovery 严格互斥且二选一，同时设置或同时缺失时中断。
    - target 命中 autoDiscovery 模式时委托 cilium.definitions.bgpAutoDiscovery，否则按 peerAddress 校验 IPv4/IPv6。
    - 只输出 peer 字段片段，不输出数组外层结构；未知字段忽略；空集合按未设置省略。
    - 本模板失败消息使用 [cilium.definitions.bgpPeer] 前缀；委托 base.*、base.env 与 cilium.definitions.* 时保留其自身前缀。

  入参: 原生 CiliumBGPPeer map，或 peers 抽象 string。

  返回值: CiliumBGPPeer 的 YAML 字段片段。

  示例:
    {{- include "cilium.definitions.bgpPeer" (dict "name" "peer-0" "peerAddress" "192.168.1.1") }}
    {{- include "cilium.definitions.bgpPeer" "peer-0@example-peer-config#64513 -> DefaultGateway-ipv4" }}
*/ -}}
{{- define "cilium.definitions.bgpPeer" -}}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $name := "" }}
  {{- $peerASN := 0 }}
  {{- $hasPeerASN := false }}
  {{- $peerAddress := "" }}
  {{- $peerConfigRef := dict }}
  {{- $autoDiscovery := dict }}

  {{- if kindIs "string" . }}
    {{- $_shorthand := trim . }}
    {{- if not (mustRegexMatch $const.CILIUM.BGP.PEER $_shorthand) }}
      {{- fail (printf "[cilium.definitions.bgpPeer] value: '%s' does not match '<name>[@peerConfigRef.name][#peerASN] -> <target>'" $_shorthand) }}
    {{- end }}
    {{- $_identity := mustRegexReplaceAll $const.CILIUM.BGP.PEER $_shorthand "$1" | trim }}
    {{- $_target := mustRegexReplaceAll $const.CILIUM.BGP.PEER $_shorthand "$2" | trim }}
    {{- if not (mustRegexMatch $const.CILIUM.BGP.PEER_ID $_identity) }}
      {{- fail (printf "[cilium.definitions.bgpPeer] name: unsupported peer identity '%s'" $_identity) }}
    {{- end }}
    {{- $name = mustRegexReplaceAll $const.CILIUM.BGP.PEER_ID $_identity "$1" | trim }}
    {{- $_peerConfigRefName := mustRegexReplaceAll $const.CILIUM.BGP.PEER_ID $_identity "$2" | trim }}
    {{- $_peerASNRaw := mustRegexReplaceAll $const.CILIUM.BGP.PEER_ID $_identity "$3" | trim }}
    {{- if gt (len $name) 255 }}
      {{- fail (printf "[cilium.definitions.bgpPeer] name: '%s' exceeds 255 characters" $name) }}
    {{- end }}
    {{- if $_peerConfigRefName }}
      {{- $peerConfigRef = dict "name" $_peerConfigRefName }}
    {{- end }}
    {{- if $_peerASNRaw }}
      {{- $peerASN = int (include "base.int.range" (list (int (include "base.int" $_peerASNRaw)) 0 4294967295)) }}
      {{- $hasPeerASN = true }}
    {{- end }}
    {{- if mustRegexMatch $const.CILIUM.BGP.AUTO_DISCOVERY $_target }}
      {{- $_autoDiscoveryParsed := include "cilium.definitions.bgpAutoDiscovery" $_target | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_autoDiscoveryParsed) "true" }}
        {{- fail "[cilium.definitions.bgpPeer] autoDiscovery: cilium.definitions.bgpAutoDiscovery returned invalid YAML" }}
      {{- end }}
      {{- if empty $_autoDiscoveryParsed }}
        {{- fail "[cilium.definitions.bgpPeer] autoDiscovery: cilium.definitions.bgpAutoDiscovery returned empty output" }}
      {{- end }}
      {{- $autoDiscovery = $_autoDiscoveryParsed }}
    {{- else }}
      {{- if not (or (mustRegexMatch $const.NET.IPV4 $_target) (mustRegexMatch $const.NET.IPV6 $_target)) }}
        {{- fail (printf "[cilium.definitions.bgpPeer] peerAddress: invalid IP address '%s'" $_target) }}
      {{- end }}
      {{- $peerAddress = $_target }}
    {{- end }}

  {{- else if kindIs "map" . }}
    {{- $name = include "base.string.normalize" (include "base.get" (list . "name" (dict "required" true))) | trim }}
    {{- if not $name }}
      {{- fail "[cilium.definitions.bgpPeer] name: required field is missing or empty" }}
    {{- end }}
    {{- if gt (len $name) 255 }}
      {{- fail (printf "[cilium.definitions.bgpPeer] name: '%s' exceeds 255 characters" $name) }}
    {{- end }}

    {{- $_peerASNText := include "base.scalar.int" (include "base.get" (list . "peerASN" (dict "allowEmpty" false))) }}
    {{- if ne $_peerASNText "" }}
      {{- $peerASN = int (include "base.int.range" (list (int $_peerASNText) 0 4294967295)) }}
      {{- $hasPeerASN = true }}
    {{- end }}

    {{- $peerAddress = include "base.string.normalize" (include "base.get" (list . "peerAddress")) | trim }}
    {{- if $peerAddress }}
      {{- if not (or (mustRegexMatch $const.NET.IPV4 $peerAddress) (mustRegexMatch $const.NET.IPV6 $peerAddress)) }}
        {{- fail (printf "[cilium.definitions.bgpPeer] peerAddress: invalid IP address '%s'" $peerAddress) }}
      {{- end }}
    {{- end }}

    {{- $_peerConfigRefParsed := include "base.get" (list . "peerConfigRef") | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_peerConfigRefParsed) "true" }}
      {{- fail "[cilium.definitions.bgpPeer] peerConfigRef: must be object type" }}
    {{- end }}
    {{- $peerConfigRef = $_peerConfigRefParsed }}

    {{- $_autoDiscoveryParsed := include "base.get" (list . "autoDiscovery") | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_autoDiscoveryParsed) "true" }}
      {{- fail "[cilium.definitions.bgpPeer] autoDiscovery: must be object type" }}
    {{- end }}
    {{- if $_autoDiscoveryParsed }}
      {{- $_autoDiscoveryRendered := include "cilium.definitions.bgpAutoDiscovery" $_autoDiscoveryParsed | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_autoDiscoveryRendered) "true" }}
        {{- fail "[cilium.definitions.bgpPeer] autoDiscovery: cilium.definitions.bgpAutoDiscovery returned invalid YAML" }}
      {{- end }}
      {{- if empty $_autoDiscoveryRendered }}
        {{- fail "[cilium.definitions.bgpPeer] autoDiscovery: cilium.definitions.bgpAutoDiscovery returned empty output" }}
      {{- end }}
      {{- $autoDiscovery = $_autoDiscoveryRendered }}
    {{- end }}

  {{- else }}
    {{- fail (printf "[cilium.definitions.bgpPeer] value: must be object or string type, got '%s'" (kindOf .)) }}
  {{- end }}

  {{- if and $peerAddress $autoDiscovery }}
    {{- fail "[cilium.definitions.bgpPeer] peerAddress/autoDiscovery: must set exactly one" }}
  {{- end }}
  {{- if and (not $peerAddress) (not $autoDiscovery) }}
    {{- fail "[cilium.definitions.bgpPeer] peerAddress/autoDiscovery: must set exactly one" }}
  {{- end }}

  {{- /* name（string, 必填）: 实例内对等体唯一标识。 */ -}}
  {{- include "base.field" (list "name" $name) }}

  {{- /* peerASN（integer, 可选）: 对等体 ASN。 */ -}}
  {{- if $hasPeerASN }}
    {{- include "base.field" (list "peerASN" $peerASN "base.int") }}
  {{- end }}

  {{- /* peerAddress（string, 可选）: 对等体 IPv4 或 IPv6 地址。 */ -}}
  {{- if $peerAddress }}
    {{- include "base.field" (list "peerAddress" $peerAddress) }}
  {{- end }}

  {{- /* peerConfigRef（PeerConfigReference, 可选）: 引用 CiliumBGPPeerConfig。 */ -}}
  {{- if $peerConfigRef }}
    {{- $_peerConfigRefRendered := include "cilium.definitions.peerConfigReference" $peerConfigRef | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_peerConfigRefRendered) "true" }}
      {{- fail "[cilium.definitions.bgpPeer] peerConfigRef: cilium.definitions.peerConfigReference returned invalid YAML" }}
    {{- end }}
    {{- if empty $_peerConfigRefRendered }}
      {{- fail "[cilium.definitions.bgpPeer] peerConfigRef: cilium.definitions.peerConfigReference returned empty output" }}
    {{- end }}
    {{- include "base.field" (list "peerConfigRef" $_peerConfigRefRendered "base.map") }}
  {{- end }}

  {{- /* autoDiscovery（BGPAutoDiscovery, 可选）: 自动发现配置。 */ -}}
  {{- if $autoDiscovery }}
    {{- include "base.field" (list "autoDiscovery" $autoDiscovery "base.map") }}
  {{- end }}
{{- end }}
