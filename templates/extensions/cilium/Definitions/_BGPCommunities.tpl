{{- /*
  渲染 BGPCommunities 字段片段。

  行为 (按 CRD schema 字段顺序):
    - large (string array, 可选): RFC 8092 大团体，格式 <a>:<b>:<c>，每段范围 0–4294967295。
    - standard (string array, 可选): RFC 1997 标准团体，格式 <value>（范围 0–4294967295）或 <asn>:<local-admin>（每段范围 0–65535）。
    - wellKnown (string array, 可选): 知名团体枚举，大小写不敏感归一化为官方拼写。

  边界:
    - 只输出 communities 字段片段，不输出外层结构；未知字段忽略；空集合按未设置省略；无有效字段时输出空字符串。
    - 元素不是 string、社区格式不匹配或数值越界时中断渲染。
    - 本模板失败消息使用 [cilium.definitions.bgpCommunities] 前缀；委托 base.* 与 base.env 时保留其自身前缀。

  入参: BGPCommunities map。

  返回值: BGPCommunities 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "cilium.definitions.bgpCommunities" (dict "standard" (list "65535:65281") "wellKnown" (list "no-export")) }}
*/ -}}
{{- define "cilium.definitions.bgpCommunities" -}}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $wellKnownAllows := list "internet" "planned-shut" "accept-own" "route-filter-translated-v4" "route-filter-v4" "route-filter-translated-v6" "route-filter-v6" "llgr-stale" "no-llgr" "blackhole" "no-export" "no-advertise" "no-export-subconfed" "no-peer" }}

  {{- /* large（string array, 可选）: RFC 8092 大团体数组。 */ -}}
  {{- $_largeParsed := include "base.get" (list . "large") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_largeParsed) "true" }}
    {{- fail "[cilium.definitions.bgpCommunities] large: must be array type" }}
  {{- end }}
  {{- $large := list }}
  {{- range $index, $_item := $_largeParsed }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail (printf "[cilium.definitions.bgpCommunities] large[%d]: must be string type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
    {{- $_value := trim $_item }}
    {{- if not (mustRegexMatch $const.CILIUM.BGP.COMMUNITY.LARGE $_value) }}
      {{- fail (printf "[cilium.definitions.bgpCommunities] large[%d]: '%s' must match '<a>:<b>:<c>'" $index $_value) }}
    {{- end }}
    {{- $_first := include "base.int" (mustRegexReplaceAll $const.CILIUM.BGP.COMMUNITY.LARGE $_value "$1" | trim) }}
    {{- $_second := include "base.int" (mustRegexReplaceAll $const.CILIUM.BGP.COMMUNITY.LARGE $_value "$2" | trim) }}
    {{- $_third := include "base.int" (mustRegexReplaceAll $const.CILIUM.BGP.COMMUNITY.LARGE $_value "$3" | trim) }}
    {{- range $_segment := list $_first $_second $_third }}
      {{- $_ := include "base.int.range" (list (int $_segment) 0 4294967295) }}
    {{- end }}
    {{- $large = mustAppend $large $_value }}
  {{- end }}
  {{- if $large }}
    {{- include "base.field" (list "large" $large "base.slice") }}
  {{- end }}

  {{- /* standard（string array, 可选）: RFC 1997 标准团体数组。 */ -}}
  {{- $_standardParsed := include "base.get" (list . "standard") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_standardParsed) "true" }}
    {{- fail "[cilium.definitions.bgpCommunities] standard: must be array type" }}
  {{- end }}
  {{- $standard := list }}
  {{- range $index, $_item := $_standardParsed }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail (printf "[cilium.definitions.bgpCommunities] standard[%d]: must be string type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
    {{- $_value := trim $_item }}
    {{- if not (mustRegexMatch $const.CILIUM.BGP.COMMUNITY.STANDARD $_value) }}
      {{- fail (printf "[cilium.definitions.bgpCommunities] standard[%d]: '%s' must match '<value>' or '<asn>:<local-admin>'" $index $_value) }}
    {{- end }}
    {{- $_first := include "base.int" (mustRegexReplaceAll $const.CILIUM.BGP.COMMUNITY.STANDARD $_value "$1" | trim) }}
    {{- $_secondRaw := mustRegexReplaceAll $const.CILIUM.BGP.COMMUNITY.STANDARD $_value "$2" | trim }}
    {{- if $_secondRaw }}
      {{- $_second := include "base.int" $_secondRaw }}
      {{- $_ := include "base.int.range" (list (int $_first) 0 65535) }}
      {{- $_ := include "base.int.range" (list (int $_second) 0 65535) }}
    {{- else }}
      {{- $_ := include "base.int.range" (list (int $_first) 0 4294967295) }}
    {{- end }}
    {{- $standard = mustAppend $standard $_value }}
  {{- end }}
  {{- if $standard }}
    {{- include "base.field" (list "standard" $standard "base.slice") }}
  {{- end }}

  {{- /* wellKnown（string array, 可选）: 知名团体枚举数组。 */ -}}
  {{- $_wellKnownParsed := include "base.get" (list . "wellKnown") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_wellKnownParsed) "true" }}
    {{- fail "[cilium.definitions.bgpCommunities] wellKnown: must be array type" }}
  {{- end }}
  {{- $wellKnown := list }}
  {{- range $index, $_item := $_wellKnownParsed }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail (printf "[cilium.definitions.bgpCommunities] wellKnown[%d]: must be string type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
    {{- $_value := trim $_item }}
    {{- if not (has (lower $_value) $wellKnownAllows) }}
      {{- fail (printf "[cilium.definitions.bgpCommunities] wellKnown[%d]: must be one of %s, got '%s'" $index (join ", " $wellKnownAllows) $_value) }}
    {{- end }}
    {{- $wellKnown = mustAppend $wellKnown (include "base.string.enum" (list $_value $wellKnownAllows)) }}
  {{- end }}
  {{- if $wellKnown }}
    {{- include "base.field" (list "wellKnown" $wellKnown "base.slice") }}
  {{- end }}
{{- end }}
