{{- /*
  渲染 BGPAdvertisement 字段片段。

  行为 (按 CRD schema 字段顺序):
    - advertisementType (string, 必填): 枚举 PodCIDR、CiliumPodIPPool、Service、Interface，大小写不敏感归一化。
    - attributes (BGPAttributes, 可选): 委托 cilium.definitions.bgpAttributes。
    - interface (BGPInterfaceOptions, 可选): 委托 cilium.definitions.bgpInterfaceOptions，仅 Interface 类型使用。
    - selector (LabelSelector, 可选): 委托 definitions.labelSelector，PodCIDR 类型不适用。
    - service (BGPServiceOptions, 可选): 委托 cilium.definitions.bgpServiceOptions，仅 Service 类型使用。

  边界:
    - Service 时必须且仅可设置 service；Interface 时必须且仅可设置 interface；PodCIDR 时不得设置 selector。
    - 只输出 advertisements 元素字段片段，不输出数组外层结构；未知字段忽略。
    - 非法枚举、CEL 互斥违例、嵌套对象类型非法或委托失败时中断渲染。
    - 本模板失败消息使用 [cilium.definitions.bgpAdvertisementItem] 前缀；委托 base.*、definitions.* 与 cilium.* 时保留其自身前缀。

  入参: BGPAdvertisement map。

  返回值: BGPAdvertisement 的 YAML 字段片段。

  示例:
    {{- include "cilium.definitions.bgpAdvertisementItem" (dict "advertisementType" "PodCIDR") }}
    {{- include "cilium.definitions.bgpAdvertisementItem" (dict "advertisementType" "Interface" "interface" (dict "name" "eth0")) }}
*/ -}}
{{- define "cilium.definitions.bgpAdvertisementItem" -}}
  {{- $typeAllows := list "PodCIDR" "CiliumPodIPPool" "Service" "Interface" }}
  {{- $typeTokens := list "podcidr" "ciliumpodippool" "service" "interface" }}

  {{- /* advertisementType（string, 必填）: 通告类型枚举。 */ -}}
  {{- $advertisementType := include "base.string.normalize" (include "base.get" (list . "advertisementType" (dict "required" true))) | trim }}
  {{- if not $advertisementType }}
    {{- fail "[cilium.definitions.bgpAdvertisementItem] advertisementType: required field is missing or empty" }}
  {{- end }}
  {{- if not (has (lower $advertisementType) $typeTokens) }}
    {{- fail (printf "[cilium.definitions.bgpAdvertisementItem] advertisementType: must be one of PodCIDR, CiliumPodIPPool, Service, Interface, got '%s'" $advertisementType) }}
  {{- end }}
  {{- $advertisementType = include "base.string.enum" (list $advertisementType $typeAllows) }}

  {{- $_attributesParsed := include "base.get" (list . "attributes") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_attributesParsed) "true" }}
    {{- fail "[cilium.definitions.bgpAdvertisementItem] attributes: must be object type" }}
  {{- end }}
  {{- $_interfaceParsed := include "base.get" (list . "interface") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_interfaceParsed) "true" }}
    {{- fail "[cilium.definitions.bgpAdvertisementItem] interface: must be object type" }}
  {{- end }}
  {{- $_selectorParsed := include "base.get" (list . "selector") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_selectorParsed) "true" }}
    {{- fail "[cilium.definitions.bgpAdvertisementItem] selector: must be object type" }}
  {{- end }}
  {{- $_serviceParsed := include "base.get" (list . "service") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_serviceParsed) "true" }}
    {{- fail "[cilium.definitions.bgpAdvertisementItem] service: must be object type" }}
  {{- end }}

  {{- if eq $advertisementType "Service" }}
    {{- if not $_serviceParsed }}
      {{- fail "[cilium.definitions.bgpAdvertisementItem] service: required when advertisementType is Service" }}
    {{- end }}
  {{- else if $_serviceParsed }}
    {{- fail "[cilium.definitions.bgpAdvertisementItem] service: only allowed when advertisementType is Service" }}
  {{- end }}
  {{- if eq $advertisementType "Interface" }}
    {{- if not $_interfaceParsed }}
      {{- fail "[cilium.definitions.bgpAdvertisementItem] interface: required when advertisementType is Interface" }}
    {{- end }}
  {{- else if $_interfaceParsed }}
    {{- fail "[cilium.definitions.bgpAdvertisementItem] interface: only allowed when advertisementType is Interface" }}
  {{- end }}
  {{- if and (eq $advertisementType "PodCIDR") $_selectorParsed }}
    {{- fail "[cilium.definitions.bgpAdvertisementItem] selector: not allowed when advertisementType is PodCIDR" }}
  {{- end }}

  {{- /* advertisementType（string, 必填）: 通告类型枚举。 */ -}}
  {{- include "base.field" (list "advertisementType" $advertisementType "base.string" $typeAllows) }}

  {{- /* attributes（BGPAttributes, 可选）: 附加路由属性。 */ -}}
  {{- if $_attributesParsed }}
    {{- $_attributes := include "cilium.definitions.bgpAttributes" $_attributesParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_attributes) "true" }}
      {{- fail "[cilium.definitions.bgpAdvertisementItem] attributes: cilium.definitions.bgpAttributes returned invalid YAML" }}
    {{- end }}
    {{- if $_attributes }}
      {{- include "base.field" (list "attributes" $_attributes "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* interface（BGPInterfaceOptions, 可选）: Interface 类型通告的网络接口。 */ -}}
  {{- if $_interfaceParsed }}
    {{- $_interface := include "cilium.definitions.bgpInterfaceOptions" $_interfaceParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_interface) "true" }}
      {{- fail "[cilium.definitions.bgpAdvertisementItem] interface: cilium.definitions.bgpInterfaceOptions returned invalid YAML" }}
    {{- end }}
    {{- if empty $_interface }}
      {{- fail "[cilium.definitions.bgpAdvertisementItem] interface: cilium.definitions.bgpInterfaceOptions returned empty output" }}
    {{- end }}
    {{- include "base.field" (list "interface" $_interface "base.map") }}
  {{- end }}

  {{- /* selector（LabelSelector, 可选）: 选择通告对象。 */ -}}
  {{- if $_selectorParsed }}
    {{- $_selector := include "definitions.labelSelector" $_selectorParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_selector) "true" }}
      {{- fail "[cilium.definitions.bgpAdvertisementItem] selector: definitions.labelSelector returned invalid YAML" }}
    {{- end }}
    {{- if $_selector }}
      {{- include "base.field" (list "selector" $_selector "base.map") }}
    {{- else }}
      {{- fail "[cilium.definitions.bgpAdvertisementItem] selector: definitions.labelSelector returned empty output" }}
    {{- end }}
  {{- end }}

  {{- /* service（BGPServiceOptions, 可选）: Service 类型通告地址配置。 */ -}}
  {{- if $_serviceParsed }}
    {{- $_service := include "cilium.definitions.bgpServiceOptions" $_serviceParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_service) "true" }}
      {{- fail "[cilium.definitions.bgpAdvertisementItem] service: cilium.definitions.bgpServiceOptions returned invalid YAML" }}
    {{- end }}
    {{- if empty $_service }}
      {{- fail "[cilium.definitions.bgpAdvertisementItem] service: cilium.definitions.bgpServiceOptions returned empty output" }}
    {{- end }}
    {{- include "base.field" (list "service" $_service "base.map") }}
  {{- end }}
{{- end }}
