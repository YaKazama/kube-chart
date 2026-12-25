{{- /*
  渲染 BGPPolicyDefinedSetsService spec 字段片段。

  行为 (按 CRD schema 字段顺序):
    - name (string, 必填): Defined Set 名称；存在其他有效 spec 字段时缺失或为空中断。
    - definedType (string, 可选): 集合类型，非空时输出。
    - List (string array, 可选): 字符串列表，字段名保持首字母大写。
    - prefixList (PrefixListItem array, 可选): 逐项委托 loxilb.definitions.prefixListItem，空项省略。

  边界: 只输出 spec 字段片段，不输出 spec 外层键；未知字段忽略；name 与其他可选字段清洗后均为空时输出空字符串；非数组、元素类型非法或下游解析失败时中断渲染。

  入参: BGPPolicyDefinedSetsService 上下文 map。

  返回值: BGPPolicyDefinedSetsServiceSpec 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "loxilb.bgpPolicyDefinedSetsServiceSpec" (dict "name" "ps2" "definedType" "prefix") }}
*/ -}}
{{- define "loxilb.bgpPolicyDefinedSetsServiceSpec" -}}
  {{- /* name（string, 必填）: Defined Set 名称。 */ -}}
  {{- $name := include "base.string.normalize" (include "base.get" (list . "name")) | trim }}

  {{- /* definedType（string, 可选）: 集合类型。 */ -}}
  {{- $definedType := include "base.string.normalize" (include "base.get" (list . "definedType")) | trim }}

  {{- /* List（string array, 可选）: 字符串列表。 */ -}}
  {{- $_listParsed := include "base.get" (list . "List") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_listParsed) "true" }}
    {{- fail "[loxilb.bgpPolicyDefinedSetsServiceSpec] List: must be array type" }}
  {{- end }}
  {{- $list := list }}
  {{- range $index, $_item := $_listParsed }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail (printf "[loxilb.bgpPolicyDefinedSetsServiceSpec] List[%d]: must be string type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
    {{- $_itemTrimmed := trim $_item }}
    {{- if $_itemTrimmed }}
      {{- $list = mustAppend $list $_itemTrimmed }}
    {{- end }}
  {{- end }}

  {{- /* prefixList（PrefixListItem array, 可选）: 前缀集合列表。 */ -}}
  {{- $_prefixListParsed := include "base.get" (list . "prefixList") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_prefixListParsed) "true" }}
    {{- fail "[loxilb.bgpPolicyDefinedSetsServiceSpec] prefixList: must be array type" }}
  {{- end }}
  {{- $prefixList := list }}
  {{- range $index, $_item := $_prefixListParsed }}
    {{- if not (kindIs "map" $_item) }}
      {{- fail (printf "[loxilb.bgpPolicyDefinedSetsServiceSpec] prefixList[%d]: must be object type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
    {{- $_rendered := include "loxilb.definitions.prefixListItem" $_item | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail (printf "[loxilb.bgpPolicyDefinedSetsServiceSpec] prefixList[%d]: loxilb.definitions.prefixListItem returned invalid YAML" $index) }}
    {{- end }}
    {{- if $_rendered }}
      {{- $prefixList = mustAppend $prefixList $_rendered }}
    {{- end }}
  {{- end }}

  {{- if or $name $definedType $list $prefixList }}
    {{- if not $name }}
      {{- fail "[loxilb.bgpPolicyDefinedSetsServiceSpec] name: required field is missing or empty" }}
    {{- end }}
    {{- include "base.field" (list "name" $name "quote") }}

    {{- if $definedType }}
      {{- include "base.field" (list "definedType" $definedType "quote") }}
    {{- end }}

    {{- if $list }}
      {{- include "base.field" (list "List" $list "base.slice") }}
    {{- end }}

    {{- if $prefixList }}
      {{- include "base.field" (list "prefixList" $prefixList "base.slice") }}
    {{- end }}
  {{- end }}
{{- end }}
