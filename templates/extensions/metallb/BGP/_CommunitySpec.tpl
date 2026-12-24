{{- /*
  渲染 MetalLB CommunitySpec 字段片段。

  行为 (按 MetalLB API 文档字段顺序):
    - communities (CommunityAlias array, 可选): 缺失、null 或为空时省略；每项委托 metallb.definitions.communityAlias。

  边界:
    - 只输出当前层字段，未声明键静默忽略。
    - 不校验 BGP community 值格式。

  入参: CommunitySpec 字段 map，可包含 communities。

  返回值: 可嵌入 Community 的 spec 下的 YAML 字段片段；非法入参中断渲染。

  示例:
    {{- include "metallb.bgp.communitySpec" (dict "communities" (list (dict "name" "my-community" "value" "1234:1234"))) }}
*/ -}}
{{- define "metallb.bgp.communitySpec" -}}
  {{- /* communities（CommunityAlias array, 可选）: 缺失、null 或为空时省略，非 array 中断。 */ -}}
  {{- $_communitiesParsed := include "base.get" (list . "communities") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_communitiesParsed) "true" }}
    {{- fail "[metallb.bgp.communitySpec] communities: must be array type" }}
  {{- end }}
  {{- $communities := list }}
  {{- range $_item := $_communitiesParsed }}
    {{- if not (kindIs "map" $_item) }}
      {{- fail "[metallb.bgp.communitySpec] communities: each item must be object type" }}
    {{- end }}
    {{- $_rendered := include "metallb.definitions.communityAlias" $_item | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail "[metallb.bgp.communitySpec] communities: metallb.definitions.communityAlias returned invalid YAML" }}
    {{- end }}
    {{- if $_rendered }}
      {{- $communities = mustAppend $communities $_rendered }}
    {{- end }}
  {{- end }}
  {{- if $communities }}
    {{- include "base.field" (list "communities" $communities "base.slice") }}
  {{- end }}
{{- end }}
