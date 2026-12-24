{{- /*
  渲染 BGPAttributes 字段片段。

  行为 (按 CRD schema 字段顺序):
    - communities (BGPCommunities, 可选): 委托 cilium.definitions.bgpCommunities。
    - localPreference (integer, 可选): 本地优先级，无范围限制，支持负数与带符号整数字符串。

  边界:
    - 只输出 attributes 字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - communities 委托失败或 localPreference 非整数时中断渲染。
    - 本模板失败消息使用 [cilium.definitions.bgpAttributes] 前缀；委托 base.* 与 cilium.* 时保留其自身前缀。

  入参: BGPAttributes map。

  返回值: BGPAttributes 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "cilium.definitions.bgpAttributes" (dict "localPreference" 100) }}
*/ -}}
{{- define "cilium.definitions.bgpAttributes" -}}
  {{- /* communities（BGPCommunities, 可选）: BGP 社区属性。 */ -}}
  {{- $_communitiesParsed := include "base.get" (list . "communities") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_communitiesParsed) "true" }}
    {{- fail "[cilium.definitions.bgpAttributes] communities: must be object type" }}
  {{- end }}
  {{- if $_communitiesParsed }}
    {{- $_communities := include "cilium.definitions.bgpCommunities" $_communitiesParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_communities) "true" }}
      {{- fail "[cilium.definitions.bgpAttributes] communities: cilium.definitions.bgpCommunities returned invalid YAML" }}
    {{- end }}
    {{- if $_communities }}
      {{- include "base.field" (list "communities" $_communities "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* localPreference（integer, 可选）: 本地优先级。 */ -}}
  {{- $localPreference := "" }}
  {{- $_localPreferenceRaw := include "base.get" (list . "localPreference" (dict "allowEmpty" false)) | trim }}
  {{- if $_localPreferenceRaw }}
    {{- $_localPreferenceScalar := include "base.scalar" $_localPreferenceRaw | fromYaml }}
    {{- $localPreference = include "base.signedInt" $_localPreferenceScalar.value }}
  {{- end }}
  {{- if ne $localPreference "" }}
    {{- include "base.field" (list "localPreference" $localPreference "base.signedInt") }}
  {{- end }}
{{- end }}
