{{- /*
  渲染 MetalLB L2AdvertisementSpec 字段片段。

  行为 (按 MetalLB API 文档字段顺序):
    - ipAddressPools (string array, 可选): 缺失、null 或为空时省略，非 array 中断。
    - ipAddressPoolSelectors (LabelSelector array, 可选): 每项委托 definitions.labelSelector。
    - nodeSelectors (LabelSelector array, 可选): 每项委托 definitions.labelSelector。
    - preferredNodeSelectors (PreferredNodeSelector array, 可选): 每项委托 metallb.definitions.preferredNodeSelector。
    - interfaces (string array, 可选): 缺失、null 或为空时省略，非 array 中断。
    - serviceSelectors (LabelSelector array, 可选): 每项委托 definitions.labelSelector。

  边界:
    - 只输出当前层字段，未声明键静默忽略；所有字段可选。
    - 不注入默认值，不校验接口名与通告范围语义。

  入参: L2AdvertisementSpec 字段 map，可包含 ipAddressPools、ipAddressPoolSelectors、nodeSelectors、preferredNodeSelectors、interfaces、serviceSelectors。

  返回值: 可嵌入 L2Advertisement 的 spec 下的 YAML 字段片段；非法入参中断渲染。

  示例:
    {{- include "metallb.l2.l2AdvertisementSpec" (dict "ipAddressPools" (list "example-pool")) }}
*/ -}}
{{- define "metallb.l2.l2AdvertisementSpec" -}}
  {{- /* ipAddressPools（string array, 可选）: 缺失、null 或为空时省略，非 array 中断。 */ -}}
  {{- $_ipAddressPoolsParsed := include "base.get" (list . "ipAddressPools") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_ipAddressPoolsParsed) "true" }}
    {{- fail "[metallb.l2.l2AdvertisementSpec] ipAddressPools: must be array type" }}
  {{- end }}
  {{- $ipAddressPools := toStrings $_ipAddressPoolsParsed }}
  {{- if $ipAddressPools }}
    {{- include "base.field" (list "ipAddressPools" $ipAddressPools "base.slice") }}
  {{- end }}

  {{- /* ipAddressPoolSelectors（LabelSelector array, 可选）: 逐项委托 definitions.labelSelector，空结果省略。 */ -}}
  {{- $_ipAddressPoolSelectorsParsed := include "base.get" (list . "ipAddressPoolSelectors") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_ipAddressPoolSelectorsParsed) "true" }}
    {{- fail "[metallb.l2.l2AdvertisementSpec] ipAddressPoolSelectors: must be array type" }}
  {{- end }}
  {{- $ipAddressPoolSelectors := list }}
  {{- range $_item := $_ipAddressPoolSelectorsParsed }}
    {{- if not (kindIs "map" $_item) }}
      {{- fail "[metallb.l2.l2AdvertisementSpec] ipAddressPoolSelectors: each item must be object type" }}
    {{- end }}
    {{- $_rendered := include "definitions.labelSelector" $_item | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail "[metallb.l2.l2AdvertisementSpec] ipAddressPoolSelectors: definitions.labelSelector returned invalid YAML" }}
    {{- end }}
    {{- if empty $_rendered }}
      {{- fail "[metallb.l2.l2AdvertisementSpec] ipAddressPoolSelectors: definitions.labelSelector returned empty output" }}
    {{- end }}
    {{- $ipAddressPoolSelectors = mustAppend $ipAddressPoolSelectors $_rendered }}
  {{- end }}
  {{- if $ipAddressPoolSelectors }}
    {{- include "base.field" (list "ipAddressPoolSelectors" $ipAddressPoolSelectors "base.slice") }}
  {{- end }}

  {{- /* nodeSelectors（LabelSelector array, 可选）: 逐项委托 definitions.labelSelector，空结果省略。 */ -}}
  {{- $_nodeSelectorsParsed := include "base.get" (list . "nodeSelectors") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_nodeSelectorsParsed) "true" }}
    {{- fail "[metallb.l2.l2AdvertisementSpec] nodeSelectors: must be array type" }}
  {{- end }}
  {{- $nodeSelectors := list }}
  {{- range $_item := $_nodeSelectorsParsed }}
    {{- if not (kindIs "map" $_item) }}
      {{- fail "[metallb.l2.l2AdvertisementSpec] nodeSelectors: each item must be object type" }}
    {{- end }}
    {{- $_rendered := include "definitions.labelSelector" $_item | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail "[metallb.l2.l2AdvertisementSpec] nodeSelectors: definitions.labelSelector returned invalid YAML" }}
    {{- end }}
    {{- if empty $_rendered }}
      {{- fail "[metallb.l2.l2AdvertisementSpec] nodeSelectors: definitions.labelSelector returned empty output" }}
    {{- end }}
    {{- $nodeSelectors = mustAppend $nodeSelectors $_rendered }}
  {{- end }}
  {{- if $nodeSelectors }}
    {{- include "base.field" (list "nodeSelectors" $nodeSelectors "base.slice") }}
  {{- end }}

  {{- /* preferredNodeSelectors（PreferredNodeSelector array, 可选）: 逐项委托 metallb.definitions.preferredNodeSelector，空结果省略。 */ -}}
  {{- $_preferredNodeSelectorsParsed := include "base.get" (list . "preferredNodeSelectors") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_preferredNodeSelectorsParsed) "true" }}
    {{- fail "[metallb.l2.l2AdvertisementSpec] preferredNodeSelectors: must be array type" }}
  {{- end }}
  {{- $preferredNodeSelectors := list }}
  {{- range $_item := $_preferredNodeSelectorsParsed }}
    {{- if not (kindIs "map" $_item) }}
      {{- fail "[metallb.l2.l2AdvertisementSpec] preferredNodeSelectors: each item must be object type" }}
    {{- end }}
    {{- $_rendered := include "metallb.definitions.preferredNodeSelector" $_item | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail "[metallb.l2.l2AdvertisementSpec] preferredNodeSelectors: metallb.definitions.preferredNodeSelector returned invalid YAML" }}
    {{- end }}
    {{- if empty $_rendered }}
      {{- fail "[metallb.l2.l2AdvertisementSpec] preferredNodeSelectors: metallb.definitions.preferredNodeSelector returned empty output" }}
    {{- end }}
    {{- $preferredNodeSelectors = mustAppend $preferredNodeSelectors $_rendered }}
  {{- end }}
  {{- if $preferredNodeSelectors }}
    {{- include "base.field" (list "preferredNodeSelectors" $preferredNodeSelectors "base.slice") }}
  {{- end }}

  {{- /* interfaces（string array, 可选）: 缺失、null 或为空时省略，非 array 中断。 */ -}}
  {{- $_interfacesParsed := include "base.get" (list . "interfaces") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_interfacesParsed) "true" }}
    {{- fail "[metallb.l2.l2AdvertisementSpec] interfaces: must be array type" }}
  {{- end }}
  {{- $interfaces := toStrings $_interfacesParsed }}
  {{- if $interfaces }}
    {{- include "base.field" (list "interfaces" $interfaces "base.slice") }}
  {{- end }}

  {{- /* serviceSelectors（LabelSelector array, 可选）: 逐项委托 definitions.labelSelector，空结果省略。 */ -}}
  {{- $_serviceSelectorsParsed := include "base.get" (list . "serviceSelectors") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_serviceSelectorsParsed) "true" }}
    {{- fail "[metallb.l2.l2AdvertisementSpec] serviceSelectors: must be array type" }}
  {{- end }}
  {{- $serviceSelectors := list }}
  {{- range $_item := $_serviceSelectorsParsed }}
    {{- if not (kindIs "map" $_item) }}
      {{- fail "[metallb.l2.l2AdvertisementSpec] serviceSelectors: each item must be object type" }}
    {{- end }}
    {{- $_rendered := include "definitions.labelSelector" $_item | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail "[metallb.l2.l2AdvertisementSpec] serviceSelectors: definitions.labelSelector returned invalid YAML" }}
    {{- end }}
    {{- if empty $_rendered }}
      {{- fail "[metallb.l2.l2AdvertisementSpec] serviceSelectors: definitions.labelSelector returned empty output" }}
    {{- end }}
    {{- $serviceSelectors = mustAppend $serviceSelectors $_rendered }}
  {{- end }}
  {{- if $serviceSelectors }}
    {{- include "base.field" (list "serviceSelectors" $serviceSelectors "base.slice") }}
  {{- end }}
{{- end }}
