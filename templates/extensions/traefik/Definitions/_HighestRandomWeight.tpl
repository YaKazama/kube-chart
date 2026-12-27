{{- /*
  渲染 HighestRandomWeight 字段片段。

  行为 (按 CRD schema 字段顺序):
    - services (Service array, 可选): 参与负载均衡的 Kubernetes Service 与/或 TraefikService 列表，可带权重。

  边界:
    - 只输出 HighestRandomWeight 的字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.definitions.highestRandomWeight] 前缀；委托 base.* 时保留其自身前缀。

  入参: HighestRandomWeight map。

  返回值: HighestRandomWeight 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.definitions.highestRandomWeight" (dict "services" (list (dict "name" "example"))) }}
*/ -}}
{{- define "traefik.definitions.highestRandomWeight" -}}
  {{- /* services（Service array, 可选）: 参与负载均衡的 Kubernetes Service 与/或 TraefikService 列表，可带权重。 */ -}}
  {{- $_servicesParsed := include "base.get" (list . "services") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_servicesParsed) "true" }}
    {{- fail "[traefik.definitions.highestRandomWeight] services: must be array type" }}
  {{- end }}
  {{- $services := list }}
  {{- range $index, $_item := $_servicesParsed }}
    {{- if kindIs "map" $_item }}
      {{- $_rendered := include "traefik.definitions.service" $_item | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
        {{- fail (printf "[traefik.definitions.highestRandomWeight] services[%d]: traefik.definitions.service returned invalid YAML" $index) }}
      {{- end }}
      {{- if $_rendered }}
        {{- $services = mustAppend $services $_rendered }}
      {{- end }}

    {{- else if not (kindIs "invalid" $_item) }}
      {{- fail (printf "[traefik.definitions.highestRandomWeight] services[%d]: must be object type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
  {{- end }}
  {{- if $services }}
    {{- include "base.field" (list "services" $services "base.slice") }}
  {{- end }}
{{- end }}
