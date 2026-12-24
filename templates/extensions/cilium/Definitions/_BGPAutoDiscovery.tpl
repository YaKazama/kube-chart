{{- /*
  渲染 BGPAutoDiscovery 字段片段。

  行为 (按 CRD schema 字段顺序):
    - mode (string, 必填): 枚举 DefaultGateway、Unnumbered，大小写不敏感归一化为官方拼写。
    - defaultGateway (DefaultGateway, 可选): mode 为 DefaultGateway 时必填，委托 cilium.definitions.defaultGateway。
    - unnumbered (BGPUnnumbered, 可选): mode 为 Unnumbered 时必填，委托 cilium.definitions.bgpUnnumbered。

  边界:
    - 入参可为原生对象或 <mode>-<suffix> 抽象 string；抽象 string 缺少 - 后缀时中断。
    - defaultGateway 与 unnumbered 严格互斥且二选一，mode 与目标字段不匹配时中断。
    - 只输出自动发现字段片段，不输出 peer 外层结构；未知字段忽略。
    - 本模板失败消息使用 [cilium.definitions.bgpAutoDiscovery] 前缀；委托 base.*、base.env、cilium.definitions.defaultGateway 与 cilium.definitions.bgpUnnumbered 时保留其自身前缀。

  入参: 原生 BGPAutoDiscovery map，或 autoDiscovery 抽象 string。

  返回值: BGPAutoDiscovery 的 YAML 字段片段。

  示例:
    {{- include "cilium.definitions.bgpAutoDiscovery" (dict "mode" "DefaultGateway" "defaultGateway" (dict "addressFamily" "ipv4")) }}
    {{- include "cilium.definitions.bgpAutoDiscovery" "Unnumbered-eth1" }}
*/ -}}
{{- define "cilium.definitions.bgpAutoDiscovery" -}}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $modeAllows := list "DefaultGateway" "Unnumbered" }}
  {{- $mode := "" }}
  {{- $defaultGateway := dict }}
  {{- $unnumbered := dict }}

  {{- if kindIs "string" . }}
    {{- $_shorthand := trim . }}
    {{- if not (mustRegexMatch $const.CILIUM.BGP.AUTO_DISCOVERY $_shorthand) }}
      {{- fail (printf "[cilium.definitions.bgpAutoDiscovery] value: '%s' does not match '<mode>-<suffix>'" $_shorthand) }}
    {{- end }}
    {{- $_modeToken := mustRegexReplaceAll $const.CILIUM.BGP.AUTO_DISCOVERY $_shorthand "$1" | trim }}
    {{- $_suffix := mustRegexReplaceAll $const.CILIUM.BGP.AUTO_DISCOVERY $_shorthand "$2" | trim }}
    {{- if not $_suffix }}
      {{- fail "[cilium.definitions.bgpAutoDiscovery] mode: shorthand requires a '-' suffix" }}
    {{- end }}
    {{- $mode = include "base.string.enum" (list $_modeToken $modeAllows) }}
    {{- if eq $mode "DefaultGateway" }}
      {{- $defaultGateway = dict "addressFamily" $_suffix }}
    {{- else }}
      {{- $unnumbered = dict "interface" $_suffix }}
    {{- end }}

  {{- else if kindIs "map" . }}
    {{- $modeRaw := include "base.string.normalize" (include "base.get" (list . "mode" (dict "required" true))) | trim }}
    {{- if not $modeRaw }}
      {{- fail "[cilium.definitions.bgpAutoDiscovery] mode: required field is missing or empty" }}
    {{- end }}
    {{- if not (has (lower $modeRaw) (list "defaultgateway" "unnumbered")) }}
      {{- fail (printf "[cilium.definitions.bgpAutoDiscovery] mode: must be one of DefaultGateway, Unnumbered, got '%s'" $modeRaw) }}
    {{- end }}
    {{- $mode = include "base.string.enum" (list $modeRaw $modeAllows) }}

    {{- $_defaultGatewayParsed := include "base.get" (list . "defaultGateway") | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_defaultGatewayParsed) "true" }}
      {{- fail "[cilium.definitions.bgpAutoDiscovery] defaultGateway: must be object type" }}
    {{- end }}
    {{- $_unnumberedParsed := include "base.get" (list . "unnumbered") | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_unnumberedParsed) "true" }}
      {{- fail "[cilium.definitions.bgpAutoDiscovery] unnumbered: must be object type" }}
    {{- end }}
    {{- if and $_defaultGatewayParsed $_unnumberedParsed }}
      {{- fail "[cilium.definitions.bgpAutoDiscovery] defaultGateway/unnumbered: must set exactly one" }}
    {{- end }}
    {{- if and (not $_defaultGatewayParsed) (not $_unnumberedParsed) }}
      {{- fail "[cilium.definitions.bgpAutoDiscovery] defaultGateway/unnumbered: must set exactly one" }}
    {{- end }}

    {{- if eq $mode "DefaultGateway" }}
      {{- if not $_defaultGatewayParsed }}
        {{- fail "[cilium.definitions.bgpAutoDiscovery] defaultGateway: required when mode is DefaultGateway" }}
      {{- end }}
      {{- $defaultGateway = $_defaultGatewayParsed }}
    {{- else }}
      {{- if not $_unnumberedParsed }}
        {{- fail "[cilium.definitions.bgpAutoDiscovery] unnumbered: required when mode is Unnumbered" }}
      {{- end }}
      {{- $unnumbered = $_unnumberedParsed }}
    {{- end }}

  {{- else }}
    {{- fail (printf "[cilium.definitions.bgpAutoDiscovery] value: must be object or string type, got '%s'" (kindOf .)) }}
  {{- end }}

  {{- /* mode（string, 必填）: 自动发现模式枚举。 */ -}}
  {{- include "base.field" (list "mode" $mode "base.string" $modeAllows) }}

  {{- /* defaultGateway（DefaultGateway, 可选）: DefaultGateway 模式下的地址族配置。 */ -}}
  {{- if $defaultGateway }}
    {{- $_defaultGatewayRendered := include "cilium.definitions.defaultGateway" $defaultGateway | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_defaultGatewayRendered) "true" }}
      {{- fail "[cilium.definitions.bgpAutoDiscovery] defaultGateway: cilium.definitions.defaultGateway returned invalid YAML" }}
    {{- end }}
    {{- if empty $_defaultGatewayRendered }}
      {{- fail "[cilium.definitions.bgpAutoDiscovery] defaultGateway: cilium.definitions.defaultGateway returned empty output" }}
    {{- end }}
    {{- include "base.field" (list "defaultGateway" $_defaultGatewayRendered "base.map") }}
  {{- end }}

  {{- /* unnumbered（BGPUnnumbered, 可选）: Unnumbered 模式下的接口配置。 */ -}}
  {{- if $unnumbered }}
    {{- $_unnumberedRendered := include "cilium.definitions.bgpUnnumbered" $unnumbered | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_unnumberedRendered) "true" }}
      {{- fail "[cilium.definitions.bgpAutoDiscovery] unnumbered: cilium.definitions.bgpUnnumbered returned invalid YAML" }}
    {{- end }}
    {{- if empty $_unnumberedRendered }}
      {{- fail "[cilium.definitions.bgpAutoDiscovery] unnumbered: cilium.definitions.bgpUnnumbered returned empty output" }}
    {{- end }}
    {{- include "base.field" (list "unnumbered" $_unnumberedRendered "base.map") }}
  {{- end }}
{{- end }}
