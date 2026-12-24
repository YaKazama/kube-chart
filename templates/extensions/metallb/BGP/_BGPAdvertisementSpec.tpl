{{- /*
  渲染 MetalLB BGPAdvertisementSpec 字段片段。

  行为 (按 MetalLB API 文档字段顺序):
    - aggregationLength (integer, 可选): 缺失或 null 时不输出，最小 1，默认 32 由 API 生效。
    - aggregationLengthV6 (integer, 可选): 缺失或 null 时不输出，无范围限制，默认 128 由 API 生效。
    - localPref (integer, 可选): 缺失或 null 时不输出，无范围限制。
    - asPathPrepend (integer, 可选): 缺失或 null 时不输出，闭区间 1-10。
    - communities (string array, 可选): 缺失、null 或为空时省略。
    - ipAddressPools (string array, 可选): 缺失、null 或为空时省略。
    - ipAddressPoolSelectors (LabelSelector array, 可选): 每项委托 definitions.labelSelector。
    - peers (string array, 可选): 缺失、null 或为空时省略。
    - nodeSelectors (LabelSelector array, 可选): 每项委托 definitions.labelSelector。
    - serviceSelectors (LabelSelector array, 可选): 每项委托 definitions.labelSelector；非空时仅允许默认聚合长度 32/128。

  边界:
    - 只输出当前层字段，未声明键静默忽略；所有字段可选，不注入默认值。
    - serviceSelectors 非空且显式 aggregationLength 不为 32，或显式 aggregationLengthV6 不为 128 时中断。
    - community 值格式、对等体选择语义不在模板校验范围。

  入参: BGPAdvertisementSpec 字段 map，可包含上述字段。

  返回值: 可嵌入 BGPAdvertisement 的 spec 下的 YAML 字段片段；非法入参中断渲染。

  示例:
    {{- include "metallb.bgp.bgpAdvertisementSpec" (dict "aggregationLength" 24 "communities" (list "1234:1234")) }}
*/ -}}
{{- define "metallb.bgp.bgpAdvertisementSpec" -}}
  {{- $_serviceSelectorsParsed := include "base.get" (list . "serviceSelectors") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_serviceSelectorsParsed) "true" }}
    {{- fail "[metallb.bgp.bgpAdvertisementSpec] serviceSelectors: must be array type" }}
  {{- end }}

  {{- /* aggregationLength（integer, 可选）: 缺失或 null 时不输出，最小 1，默认 32 由 API 生效。 */ -}}
  {{- $_aggregationLengthRaw := include "base.get" (list . "aggregationLength" (dict "allowEmpty" false)) }}
  {{- $hasAggregationLength := ne $_aggregationLengthRaw "" }}
  {{- $aggregationLength := 0 }}
  {{- if $hasAggregationLength }}
    {{- $_aggregationLengthText := include "base.scalar.int" (list $_aggregationLengthRaw true) }}
    {{- $aggregationLength = int (include "base.int.range" (list (int (include "base.signedInt" $_aggregationLengthText)) 1)) }}
  {{- end }}

  {{- /* aggregationLengthV6（integer, 可选）: 缺失或 null 时不输出，无范围限制，默认 128 由 API 生效。 */ -}}
  {{- $_aggregationLengthV6Raw := include "base.get" (list . "aggregationLengthV6" (dict "allowEmpty" false)) }}
  {{- $hasAggregationLengthV6 := ne $_aggregationLengthV6Raw "" }}
  {{- $aggregationLengthV6 := 0 }}
  {{- if $hasAggregationLengthV6 }}
    {{- $_aggregationLengthV6Text := include "base.scalar.int" (list $_aggregationLengthV6Raw true) }}
    {{- $aggregationLengthV6 = int (include "base.signedInt" $_aggregationLengthV6Text) }}
  {{- end }}

  {{- if and $_serviceSelectorsParsed (or (and $hasAggregationLength (ne $aggregationLength 32)) (and $hasAggregationLengthV6 (ne $aggregationLengthV6 128))) }}
    {{- fail "[metallb.bgp.bgpAdvertisementSpec] serviceSelectors: mutually exclusive with non-default aggregationLength or aggregationLengthV6" }}
  {{- end }}

  {{- if $hasAggregationLength }}
    {{- include "base.field" (list "aggregationLength" $aggregationLength "base.int") }}
  {{- end }}

  {{- if $hasAggregationLengthV6 }}
    {{- include "base.field" (list "aggregationLengthV6" $aggregationLengthV6 "base.int") }}
  {{- end }}

  {{- /* localPref（integer, 可选）: 缺失或 null 时不输出，无范围限制。 */ -}}
  {{- $_localPrefRaw := include "base.get" (list . "localPref" (dict "allowEmpty" false)) }}
  {{- if $_localPrefRaw }}
    {{- $_localPrefText := include "base.scalar.int" (list $_localPrefRaw true) }}
    {{- $localPref := int (include "base.signedInt" $_localPrefText) }}
    {{- include "base.field" (list "localPref" $localPref "base.int") }}
  {{- end }}

  {{- /* asPathPrepend（integer, 可选）: 缺失或 null 时不输出，闭区间 1-10。 */ -}}
  {{- $_asPathPrependRaw := include "base.get" (list . "asPathPrepend" (dict "allowEmpty" false)) }}
  {{- if $_asPathPrependRaw }}
    {{- $_asPathPrependText := include "base.scalar.int" (list $_asPathPrependRaw true) }}
    {{- $asPathPrepend := int (include "base.int.range" (list (int (include "base.signedInt" $_asPathPrependText)) 1 10)) }}
    {{- include "base.field" (list "asPathPrepend" $asPathPrepend "base.int") }}
  {{- end }}

  {{- /* communities（string array, 可选）: 缺失、null 或为空时省略，非 array 中断。 */ -}}
  {{- $_communitiesParsed := include "base.get" (list . "communities") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_communitiesParsed) "true" }}
    {{- fail "[metallb.bgp.bgpAdvertisementSpec] communities: must be array type" }}
  {{- end }}
  {{- $communities := toStrings $_communitiesParsed }}
  {{- if $communities }}
    {{- include "base.field" (list "communities" $communities "base.slice") }}
  {{- end }}

  {{- /* ipAddressPools（string array, 可选）: 缺失、null 或为空时省略，非 array 中断。 */ -}}
  {{- $_ipAddressPoolsParsed := include "base.get" (list . "ipAddressPools") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_ipAddressPoolsParsed) "true" }}
    {{- fail "[metallb.bgp.bgpAdvertisementSpec] ipAddressPools: must be array type" }}
  {{- end }}
  {{- $ipAddressPools := toStrings $_ipAddressPoolsParsed }}
  {{- if $ipAddressPools }}
    {{- include "base.field" (list "ipAddressPools" $ipAddressPools "base.slice") }}
  {{- end }}

  {{- /* ipAddressPoolSelectors（LabelSelector array, 可选）: 逐项委托 definitions.labelSelector，空结果省略。 */ -}}
  {{- $_ipAddressPoolSelectorsParsed := include "base.get" (list . "ipAddressPoolSelectors") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_ipAddressPoolSelectorsParsed) "true" }}
    {{- fail "[metallb.bgp.bgpAdvertisementSpec] ipAddressPoolSelectors: must be array type" }}
  {{- end }}
  {{- $ipAddressPoolSelectors := list }}
  {{- range $_item := $_ipAddressPoolSelectorsParsed }}
    {{- if not (kindIs "map" $_item) }}
      {{- fail "[metallb.bgp.bgpAdvertisementSpec] ipAddressPoolSelectors: each item must be object type" }}
    {{- end }}
    {{- $_rendered := include "definitions.labelSelector" $_item | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail "[metallb.bgp.bgpAdvertisementSpec] ipAddressPoolSelectors: definitions.labelSelector returned invalid YAML" }}
    {{- end }}
    {{- if empty $_rendered }}
      {{- fail "[metallb.bgp.bgpAdvertisementSpec] ipAddressPoolSelectors: definitions.labelSelector returned empty output" }}
    {{- end }}
    {{- $ipAddressPoolSelectors = mustAppend $ipAddressPoolSelectors $_rendered }}
  {{- end }}
  {{- if $ipAddressPoolSelectors }}
    {{- include "base.field" (list "ipAddressPoolSelectors" $ipAddressPoolSelectors "base.slice") }}
  {{- end }}

  {{- /* peers（string array, 可选）: 缺失、null 或为空时省略，非 array 中断。 */ -}}
  {{- $_peersParsed := include "base.get" (list . "peers") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_peersParsed) "true" }}
    {{- fail "[metallb.bgp.bgpAdvertisementSpec] peers: must be array type" }}
  {{- end }}
  {{- $peers := toStrings $_peersParsed }}
  {{- if $peers }}
    {{- include "base.field" (list "peers" $peers "base.slice") }}
  {{- end }}

  {{- /* nodeSelectors（LabelSelector array, 可选）: 逐项委托 definitions.labelSelector，空结果省略。 */ -}}
  {{- $_nodeSelectorsParsed := include "base.get" (list . "nodeSelectors") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_nodeSelectorsParsed) "true" }}
    {{- fail "[metallb.bgp.bgpAdvertisementSpec] nodeSelectors: must be array type" }}
  {{- end }}
  {{- $nodeSelectors := list }}
  {{- range $_item := $_nodeSelectorsParsed }}
    {{- if not (kindIs "map" $_item) }}
      {{- fail "[metallb.bgp.bgpAdvertisementSpec] nodeSelectors: each item must be object type" }}
    {{- end }}
    {{- $_rendered := include "definitions.labelSelector" $_item | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail "[metallb.bgp.bgpAdvertisementSpec] nodeSelectors: definitions.labelSelector returned invalid YAML" }}
    {{- end }}
    {{- if empty $_rendered }}
      {{- fail "[metallb.bgp.bgpAdvertisementSpec] nodeSelectors: definitions.labelSelector returned empty output" }}
    {{- end }}
    {{- $nodeSelectors = mustAppend $nodeSelectors $_rendered }}
  {{- end }}
  {{- if $nodeSelectors }}
    {{- include "base.field" (list "nodeSelectors" $nodeSelectors "base.slice") }}
  {{- end }}

  {{- /* serviceSelectors（LabelSelector array, 可选）: 逐项委托 definitions.labelSelector，空结果省略。 */ -}}
  {{- $serviceSelectors := list }}
  {{- range $_item := $_serviceSelectorsParsed }}
    {{- if not (kindIs "map" $_item) }}
      {{- fail "[metallb.bgp.bgpAdvertisementSpec] serviceSelectors: each item must be object type" }}
    {{- end }}
    {{- $_rendered := include "definitions.labelSelector" $_item | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail "[metallb.bgp.bgpAdvertisementSpec] serviceSelectors: definitions.labelSelector returned invalid YAML" }}
    {{- end }}
    {{- if empty $_rendered }}
      {{- fail "[metallb.bgp.bgpAdvertisementSpec] serviceSelectors: definitions.labelSelector returned empty output" }}
    {{- end }}
    {{- $serviceSelectors = mustAppend $serviceSelectors $_rendered }}
  {{- end }}
  {{- if $serviceSelectors }}
    {{- include "base.field" (list "serviceSelectors" $serviceSelectors "base.slice") }}
  {{- end }}
{{- end }}
