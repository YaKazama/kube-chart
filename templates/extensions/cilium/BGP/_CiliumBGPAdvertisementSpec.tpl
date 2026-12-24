{{- /*
  渲染 CiliumBGPAdvertisement spec 字段片段。

  行为:
    - advertisements (BGPAdvertisement array, 必填): 非空数组，逐元素委托 cilium.definitions.bgpAdvertisementItem。

  边界:
    - 只输出 spec 字段片段，不输出 spec 外层键。
    - advertisements 缺失、为空、元素不是对象或下游解析失败时中断渲染。
    - 本模板失败消息使用 [cilium.bgpAdvertisementSpec] 前缀；委托 base.* 与 cilium.* 时保留其自身前缀。

  入参: CiliumBGPAdvertisement 上下文 map。

  返回值: CiliumBGPAdvertisementSpec 的 YAML 字段片段。

  示例:
    {{- include "cilium.bgpAdvertisementSpec" (dict "advertisements" (list (dict "advertisementType" "PodCIDR"))) }}
*/ -}}
{{- define "cilium.bgpAdvertisementSpec" -}}
  {{- /* advertisements（BGPAdvertisement array, 必填）: BGP 通告条目数组。 */ -}}
  {{- $_advertisementsParsed := include "base.get" (list . "advertisements" (dict "required" true)) | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_advertisementsParsed) "true" }}
    {{- fail "[cilium.bgpAdvertisementSpec] advertisements: must be array type" }}
  {{- end }}
  {{- $advertisements := list }}
  {{- range $index, $_item := $_advertisementsParsed }}
    {{- if not (kindIs "map" $_item) }}
      {{- fail (printf "[cilium.bgpAdvertisementSpec] advertisements[%d]: must be object type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
    {{- $_itemParsed := include "cilium.definitions.bgpAdvertisementItem" $_item | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_itemParsed) "true" }}
      {{- fail (printf "[cilium.bgpAdvertisementSpec] advertisements[%d]: cilium.definitions.bgpAdvertisementItem returned invalid YAML" $index) }}
    {{- end }}
    {{- if empty $_itemParsed }}
      {{- fail (printf "[cilium.bgpAdvertisementSpec] advertisements[%d]: cilium.definitions.bgpAdvertisementItem returned empty output" $index) }}
    {{- end }}
    {{- $advertisements = mustAppend $advertisements $_itemParsed }}
  {{- end }}
  {{- include "base.field" (list "advertisements" $advertisements "base.slice") }}
{{- end }}
