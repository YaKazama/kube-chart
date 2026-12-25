{{- /*
  渲染 Egress spec 字段片段。

  行为 (按 CRD schema 字段顺序):
    - addresses (string array, 可选): 目标 Pod IP 列表，逐项校验为 string，空时省略。
    - vip (string, 可选): SNAT VIP，非空时输出。
    - selector (object, 可选): string 键值映射，值必须为 string，空时省略。

  边界: 只输出 spec 字段片段，不输出 spec 外层键；未知字段忽略；无有效字段时输出空字符串；非数组、元素类型非法或对象值非 string 时中断渲染。

  入参: Egress 上下文 map。

  返回值: EgressSpec 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "loxilb.egressSpec" (dict "addresses" (list "10.42.1.2") "vip" "172.18.0.254") }}
*/ -}}
{{- define "loxilb.egressSpec" -}}
  {{- /* addresses（string array, 可选）: 目标 Pod IP 列表。 */ -}}
  {{- $_addressesParsed := include "base.get" (list . "addresses") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_addressesParsed) "true" }}
    {{- fail "[loxilb.egressSpec] addresses: must be array type" }}
  {{- end }}
  {{- $addresses := list }}
  {{- range $index, $_item := $_addressesParsed }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail (printf "[loxilb.egressSpec] addresses[%d]: must be string type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
    {{- $_itemTrimmed := trim $_item }}
    {{- if $_itemTrimmed }}
      {{- $addresses = mustAppend $addresses $_itemTrimmed }}
    {{- end }}
  {{- end }}
  {{- if $addresses }}
    {{- include "base.field" (list "addresses" $addresses "base.slice") }}
  {{- end }}

  {{- /* vip（string, 可选）: SNAT VIP。 */ -}}
  {{- $vip := include "base.string.normalize" (include "base.get" (list . "vip")) | trim }}
  {{- if $vip }}
    {{- include "base.field" (list "vip" $vip "quote") }}
  {{- end }}

  {{- /* selector（object, 可选）: 标签选择器。 */ -}}
  {{- $_selectorParsed := include "base.get" (list . "selector") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_selectorParsed) "true" }}
    {{- fail "[loxilb.egressSpec] selector: must be object type" }}
  {{- end }}
  {{- if $_selectorParsed }}
    {{- $selector := dict }}
    {{- range $key, $_value := $_selectorParsed }}
      {{- if not (kindIs "string" $_value) }}
        {{- fail (printf "[loxilb.egressSpec] selector.%s: must be string type, got '%s'" $key (kindOf $_value)) }}
      {{- end }}
      {{- $_ := set $selector $key (trim $_value) }}
    {{- end }}
    {{- if $selector }}
      {{- include "base.field" (list "selector" $selector "base.map") }}
    {{- end }}
  {{- end }}
{{- end }}
