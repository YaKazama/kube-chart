{{- /*
  渲染 BGPServiceOptions 字段片段。

  行为 (按 CRD schema 字段顺序):
    - addresses (string array, 必填): 至少 1 项，元素枚举 LoadBalancerIP、ClusterIP、ExternalIP，大小写不敏感归一化。
    - aggregationLengthIPv4 (integer, 可选): IPv4 聚合长度，范围 0–31。
    - aggregationLengthIPv6 (integer, 可选): IPv6 聚合长度，范围 0–127。

  边界:
    - 只输出 service 字段片段，不输出外层结构；未知字段忽略。
    - addresses 缺失、为空、元素不是 string 或非法枚举，或聚合长度越界时中断渲染。
    - 本模板失败消息使用 [cilium.definitions.bgpServiceOptions] 前缀；委托 base.* 时保留其自身前缀。

  入参: BGPServiceOptions map。

  返回值: BGPServiceOptions 的 YAML 字段片段。

  示例:
    {{- include "cilium.definitions.bgpServiceOptions" (dict "addresses" (list "LoadBalancerIP" "ClusterIP") "aggregationLengthIPv4" 24) }}
*/ -}}
{{- define "cilium.definitions.bgpServiceOptions" -}}
  {{- $addressAllows := list "LoadBalancerIP" "ClusterIP" "ExternalIP" }}
  {{- $addressTokens := list "loadbalancerip" "clusterip" "externalip" }}

  {{- /* addresses（string array, 必填）: 通告地址类型数组，至少 1 项。 */ -}}
  {{- $_addressesParsed := include "base.get" (list . "addresses" (dict "required" true)) | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_addressesParsed) "true" }}
    {{- fail "[cilium.definitions.bgpServiceOptions] addresses: must be array type" }}
  {{- end }}
  {{- $addresses := list }}
  {{- range $index, $_item := $_addressesParsed }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail (printf "[cilium.definitions.bgpServiceOptions] addresses[%d]: must be string type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
    {{- $_value := trim $_item }}
    {{- if not (has (lower $_value) $addressTokens) }}
      {{- fail (printf "[cilium.definitions.bgpServiceOptions] addresses[%d]: must be one of LoadBalancerIP, ClusterIP, ExternalIP, got '%s'" $index $_value) }}
    {{- end }}
    {{- $addresses = mustAppend $addresses (include "base.string.enum" (list $_value $addressAllows)) }}
  {{- end }}
  {{- include "base.field" (list "addresses" $addresses "base.slice") }}

  {{- /* aggregationLengthIPv4（integer, 可选）: IPv4 聚合长度。 */ -}}
  {{- $aggregationLengthIPv4 := include "base.scalar.int" (include "base.get" (list . "aggregationLengthIPv4" (dict "allowEmpty" false))) }}
  {{- if ne $aggregationLengthIPv4 "" }}
    {{- include "base.field" (list "aggregationLengthIPv4" (int (include "base.int.range" (list (int $aggregationLengthIPv4) 0 31))) "base.int") }}
  {{- end }}

  {{- /* aggregationLengthIPv6（integer, 可选）: IPv6 聚合长度。 */ -}}
  {{- $aggregationLengthIPv6 := include "base.scalar.int" (include "base.get" (list . "aggregationLengthIPv6" (dict "allowEmpty" false))) }}
  {{- if ne $aggregationLengthIPv6 "" }}
    {{- include "base.field" (list "aggregationLengthIPv6" (int (include "base.int.range" (list (int $aggregationLengthIPv6) 0 127))) "base.int") }}
  {{- end }}
{{- end }}
