{{- /*
  渲染 CiliumBGPFamilyWithAdverts 字段片段。

  行为 (按 CRD schema 字段顺序):
    - afi (string, 必填): 地址族标识枚举 ipv4、ipv6、l2vpn、ls、opaque。
    - safi (string, 必填): 子地址族标识枚举。
    - advertisements (LabelSelector, 可选): 委托 definitions.labelSelector。

  边界:
    - 只输出 family 字段片段，不输出数组外层结构；未知字段忽略。
    - afi 或 safi 缺失、为空或不在允许枚举内，或 advertisements 委托失败时中断渲染。
    - 本模板失败消息使用 [cilium.definitions.bgpFamilyWithAdverts] 前缀；委托 base.* 与 definitions.* 时保留其自身前缀。

  入参: CiliumBGPFamilyWithAdverts map。

  返回值: CiliumBGPFamilyWithAdverts 的 YAML 字段片段。

  示例:
    {{- include "cilium.definitions.bgpFamilyWithAdverts" (dict "afi" "ipv4" "safi" "unicast") }}
*/ -}}
{{- define "cilium.definitions.bgpFamilyWithAdverts" -}}
  {{- $afiAllows := list "ipv4" "ipv6" "l2vpn" "ls" "opaque" }}
  {{- $safiAllows := list "unicast" "multicast" "mpls_label" "encapsulation" "vpls" "evpn" "ls" "sr_policy" "mup" "mpls_vpn" "mpls_vpn_multicast" "route_target_constraints" "flowspec_unicast" "flowspec_vpn" "key_value" }}

  {{- /* afi（string, 必填）: 地址族标识。 */ -}}
  {{- $afi := include "base.string.normalize" (include "base.get" (list . "afi" (dict "required" true))) | trim }}
  {{- if not $afi }}
    {{- fail "[cilium.definitions.bgpFamilyWithAdverts] afi: required field is missing or empty" }}
  {{- end }}
  {{- if not (has (lower $afi) $afiAllows) }}
    {{- fail (printf "[cilium.definitions.bgpFamilyWithAdverts] afi: must be one of %s, got '%s'" (join ", " $afiAllows) $afi) }}
  {{- end }}
  {{- $afi = include "base.string.enum" (list $afi $afiAllows) }}
  {{- include "base.field" (list "afi" $afi "base.string" $afiAllows) }}

  {{- /* safi（string, 必填）: 子地址族标识。 */ -}}
  {{- $safi := include "base.string.normalize" (include "base.get" (list . "safi" (dict "required" true))) | trim }}
  {{- if not $safi }}
    {{- fail "[cilium.definitions.bgpFamilyWithAdverts] safi: required field is missing or empty" }}
  {{- end }}
  {{- if not (has (lower $safi) $safiAllows) }}
    {{- fail (printf "[cilium.definitions.bgpFamilyWithAdverts] safi: must be one of %s, got '%s'" (join ", " $safiAllows) $safi) }}
  {{- end }}
  {{- $safi = include "base.string.enum" (list $safi $safiAllows) }}
  {{- include "base.field" (list "safi" $safi "base.string" $safiAllows) }}

  {{- /* advertisements（LabelSelector, 可选）: 选择此地址族要通告的 CiliumBGPAdvertisement。 */ -}}
  {{- $_advertisementsParsed := include "base.get" (list . "advertisements") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_advertisementsParsed) "true" }}
    {{- fail "[cilium.definitions.bgpFamilyWithAdverts] advertisements: must be object type" }}
  {{- end }}
  {{- if $_advertisementsParsed }}
    {{- $_advertisements := include "definitions.labelSelector" $_advertisementsParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_advertisements) "true" }}
      {{- fail "[cilium.definitions.bgpFamilyWithAdverts] advertisements: definitions.labelSelector returned invalid YAML" }}
    {{- end }}
    {{- if $_advertisements }}
      {{- include "base.field" (list "advertisements" $_advertisements "base.map") }}
    {{- else }}
      {{- fail "[cilium.definitions.bgpFamilyWithAdverts] advertisements: definitions.labelSelector returned empty output" }}
    {{- end }}
  {{- end }}
{{- end }}
