{{- /*
  渲染 CiliumBGPInstance 字段片段。

  行为 (按 CRD schema 字段顺序):
    - name (string, 必填): 实例唯一标识，长度必须位于 1–255。
    - localASN (integer, 可选): 本地 ASN，范围 1–4294967295。
    - localPort (integer, 可选): 本地监听端口，范围 1–65535。
    - peers (CiliumBGPPeer array, 可选): 元素可为原生对象或抽象 string，逐元素委托 cilium.definitions.bgpPeer。

  边界:
    - 入参可为原生对象或 bgpInstances 抽象 string；抽象 string 按 <name>[:localPort][#localASN] peers (<peer>, ...) 解析为实例对象后再按字段顺序渲染；括号内条目以空格或逗号分隔，-> 两侧允许任意数量空格。
    - 只输出实例字段片段，不输出数组外层结构；未知字段忽略；空集合按未设置省略。
    - 抽象 string 不匹配、peers 为空、元素类型非法或数值越界时中断渲染。
    - 本模板失败消息使用 [cilium.definitions.bgpInstance] 前缀；委托 base.*、base.env 与 cilium.* 时保留其自身前缀。

  入参: 原生 CiliumBGPInstance map，或 bgpInstances 抽象 string。

  返回值: CiliumBGPInstance 的 YAML 字段片段。

  示例:
    {{- include "cilium.definitions.bgpInstance" (dict "name" "instance-0" "localASN" 64512) }}
    {{- include "cilium.definitions.bgpInstance" "instance-0:179#64512 peers (peer-0 -> DefaultGateway-ipv4)" }}
*/ -}}
{{- define "cilium.definitions.bgpInstance" -}}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $instance := dict }}

  {{- if kindIs "string" . }}
    {{- $_shorthand := trim . }}
    {{- if not (mustRegexMatch $const.CILIUM.BGP.INSTANCE $_shorthand) }}
      {{- fail (printf "[cilium.definitions.bgpInstance] value: '%s' does not match '<name>[:localPort][#localASN] peers (<peers>)'" $_shorthand) }}
    {{- end }}
    {{- $_ := set $instance "name" (mustRegexReplaceAll $const.CILIUM.BGP.INSTANCE $_shorthand "$1" | trim) }}
    {{- $_localPort := mustRegexReplaceAll $const.CILIUM.BGP.INSTANCE $_shorthand "$2" | trim }}
    {{- if $_localPort }}
      {{- $_ := set $instance "localPort" $_localPort }}
    {{- end }}
    {{- $_localASN := mustRegexReplaceAll $const.CILIUM.BGP.INSTANCE $_shorthand "$3" | trim }}
    {{- if $_localASN }}
      {{- $_ := set $instance "localASN" $_localASN }}
    {{- end }}
    {{- $_peersContent := mustRegexReplaceAll $const.CILIUM.BGP.INSTANCE $_shorthand "$4" | trim }}
    {{- if not $_peersContent }}
      {{- fail "[cilium.definitions.bgpInstance] peers: required field is missing or empty" }}
    {{- end }}
    {{- $_peers := list }}
    {{- range $_entry := mustRegexFindAll $const.CILIUM.BGP.PEER_ITEM $_peersContent -1 }}
      {{- $_peers = mustAppend $_peers (trim $_entry) }}
    {{- end }}
    {{- $_remainder := mustRegexReplaceAll $const.CILIUM.BGP.PEER_ITEM $_peersContent "" }}
    {{- $_remainder = trim (mustRegexReplaceAll $const.SPLIT.SPACE_COMMA $_remainder "") }}
    {{- if or (not $_peers) $_remainder }}
      {{- fail (printf "[cilium.definitions.bgpInstance] peers: entries must be separated by space or comma in '%s'" $_peersContent) }}
    {{- end }}
    {{- $_ := set $instance "peers" $_peers }}

  {{- else if kindIs "map" . }}
    {{- $instance = . }}

  {{- else }}
    {{- fail (printf "[cilium.definitions.bgpInstance] value: must be object or string type, got '%s'" (kindOf .)) }}
  {{- end }}

  {{- /* name（string, 必填）: 实例唯一标识，长度 1–255。 */ -}}
  {{- $name := include "base.string.normalize" (include "base.get" (list $instance "name" (dict "required" true))) | trim }}
  {{- if not $name }}
    {{- fail "[cilium.definitions.bgpInstance] name: required field is missing or empty" }}
  {{- end }}
  {{- if gt (len $name) 255 }}
    {{- fail (printf "[cilium.definitions.bgpInstance] name: '%s' exceeds 255 characters" $name) }}
  {{- end }}
  {{- include "base.field" (list "name" $name) }}

  {{- /* localASN（integer, 可选）: 本地 ASN，范围 1–4294967295。 */ -}}
  {{- $localASN := include "base.scalar.int" (include "base.get" (list $instance "localASN" (dict "allowEmpty" false))) }}
  {{- if ne $localASN "" }}
    {{- include "base.field" (list "localASN" (int (include "base.int.range" (list (int $localASN) 1 4294967295))) "base.int") }}
  {{- end }}

  {{- /* localPort（integer, 可选）: 本地监听端口，范围 1–65535。 */ -}}
  {{- $localPort := include "base.scalar.int" (include "base.get" (list $instance "localPort" (dict "allowEmpty" false))) }}
  {{- if ne $localPort "" }}
    {{- include "base.field" (list "localPort" (include "base.port" $localPort) "base.int") }}
  {{- end }}

  {{- /* peers（CiliumBGPPeer array, 可选）: 对等体数组，元素可为原生对象或抽象 string。 */ -}}
  {{- $_peersParsed := include "base.get" (list $instance "peers") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_peersParsed) "true" }}
    {{- fail "[cilium.definitions.bgpInstance] peers: must be array type" }}
  {{- end }}
  {{- $peers := list }}
  {{- range $index, $_peer := $_peersParsed }}
    {{- if not (or (kindIs "map" $_peer) (kindIs "string" $_peer)) }}
      {{- fail (printf "[cilium.definitions.bgpInstance] peers[%d]: must be object or string type, got '%s'" $index (kindOf $_peer)) }}
    {{- end }}
    {{- $_peerParsed := include "cilium.definitions.bgpPeer" $_peer | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_peerParsed) "true" }}
      {{- fail (printf "[cilium.definitions.bgpInstance] peers[%d]: cilium.definitions.bgpPeer returned invalid YAML" $index) }}
    {{- end }}
    {{- if empty $_peerParsed }}
      {{- fail (printf "[cilium.definitions.bgpInstance] peers[%d]: cilium.definitions.bgpPeer returned empty output" $index) }}
    {{- end }}
    {{- $peers = mustAppend $peers $_peerParsed }}
  {{- end }}
  {{- if $peers }}
    {{- include "base.field" (list "peers" $peers "base.slice") }}
  {{- end }}
{{- end }}
