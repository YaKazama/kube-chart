{{- /*
  渲染 IPStrategy 字段片段。

  行为 (按 CRD schema 字段顺序):
    - depth (integer, 可选): 使用 X-Forwarded-For 头，从右往左第 depth 个 IP 作为客户端 IP。
    - excludedIPs (string array, 可选): 扫描 X-Forwarded-For 头并选取第一个不在列表中的 IP。
    - ipv6Subnet (integer, 可选): 把来自该 IPv6 子网的所有 IPv6 地址视为同一 IP；适用于 remoteAddrStrategy 与 depthStrategy。

  边界:
    - 只输出 IPStrategy 的字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.definitions.ipStrategy] 前缀；委托 base.* 时保留其自身前缀。

  入参: IPStrategy map。

  返回值: IPStrategy 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.definitions.ipStrategy" (dict "depth" 0) }}
*/ -}}
{{- define "traefik.definitions.ipStrategy" -}}
  {{- $_const := include "base.env" "" | fromYaml }}

  {{- /* depth（integer, 可选）: 使用 X-Forwarded-For 头，从右往左第 depth 个 IP 作为客户端 IP。 */ -}}
  {{- $_depthRaw := include "base.get" (list . "depth" (dict "allowEmpty" false)) | trim }}
  {{- if $_depthRaw }}
    {{- $_depthScalar := include "base.scalar" $_depthRaw | fromYaml }}
    {{- $_depthText := $_depthRaw }}
    {{- if mustRegexMatch $_const.TYPES.INT $_depthRaw }}
      {{- $_depthText = $_depthRaw }}

    {{- else if eq $_depthScalar.kind "string" }}
      {{- $_depthText = trim $_depthScalar.value }}

    {{- else if or (eq $_depthScalar.kind "int") (eq $_depthScalar.kind "int64") (eq $_depthScalar.kind "float64") }}
      {{- $_depthText = $_depthScalar.value }}

    {{- else if ne $_depthScalar.kind "invalid" }}
      {{- fail (printf "[traefik.definitions.ipStrategy] depth: must be integer type, got '%s'" $_depthScalar.kind) }}
    {{- end }}
    {{- if not (mustRegexMatch $_const.TYPES.INT $_depthText) }}
      {{- fail (printf "[traefik.definitions.ipStrategy] depth: must be integer type, got '%s'" $_depthText) }}
    {{- end }}
    {{- $depth := int (include "base.signedInt" $_depthText) }}
    {{- if lt $depth 0 }}
      {{- fail (printf "[traefik.definitions.ipStrategy] depth: minimum is 0, got '%d'" $depth) }}
    {{- end }}
    {{- $_ := include "base.int.range" (list $depth 0) }}
    {{- include "base.field" (list "depth" $depth "base.int") }}
  {{- end }}

  {{- /* excludedIPs（string array, 可选）: 扫描 X-Forwarded-For 头并选取第一个不在列表中的 IP。 */ -}}
  {{- $_excludedIPsParsed := include "base.get" (list . "excludedIPs") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_excludedIPsParsed) "true" }}
    {{- fail "[traefik.definitions.ipStrategy] excludedIPs: must be array type" }}
  {{- end }}
  {{- $excludedIPs := list }}
  {{- range $index, $_item := $_excludedIPsParsed }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail (printf "[traefik.definitions.ipStrategy] excludedIPs[%d]: must be string type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
    {{- $excludedIPs = mustAppend $excludedIPs (trim $_item) }}
  {{- end }}
  {{- if $excludedIPs }}
    {{- include "base.field" (list "excludedIPs" $excludedIPs "base.slice") }}
  {{- end }}

  {{- /* ipv6Subnet（integer, 可选）: 把来自该 IPv6 子网的所有 IPv6 地址视为同一 IP；适用于 remoteAddrStrategy 与 depthStrategy。 */ -}}
  {{- $_ipv6SubnetRaw := include "base.get" (list . "ipv6Subnet" (dict "allowEmpty" false)) | trim }}
  {{- if $_ipv6SubnetRaw }}
    {{- $_ipv6SubnetScalar := include "base.scalar" $_ipv6SubnetRaw | fromYaml }}
    {{- $_ipv6SubnetText := $_ipv6SubnetRaw }}
    {{- if mustRegexMatch $_const.TYPES.INT $_ipv6SubnetRaw }}
      {{- $_ipv6SubnetText = $_ipv6SubnetRaw }}

    {{- else if eq $_ipv6SubnetScalar.kind "string" }}
      {{- $_ipv6SubnetText = trim $_ipv6SubnetScalar.value }}

    {{- else if or (eq $_ipv6SubnetScalar.kind "int") (eq $_ipv6SubnetScalar.kind "int64") (eq $_ipv6SubnetScalar.kind "float64") }}
      {{- $_ipv6SubnetText = $_ipv6SubnetScalar.value }}

    {{- else if ne $_ipv6SubnetScalar.kind "invalid" }}
      {{- fail (printf "[traefik.definitions.ipStrategy] ipv6Subnet: must be integer type, got '%s'" $_ipv6SubnetScalar.kind) }}
    {{- end }}
    {{- if not (mustRegexMatch $_const.TYPES.INT $_ipv6SubnetText) }}
      {{- fail (printf "[traefik.definitions.ipStrategy] ipv6Subnet: must be integer type, got '%s'" $_ipv6SubnetText) }}
    {{- end }}
    {{- $ipv6Subnet := int (include "base.signedInt" $_ipv6SubnetText) }}
    {{- include "base.field" (list "ipv6Subnet" $ipv6Subnet "base.int") }}
  {{- end }}
{{- end }}
