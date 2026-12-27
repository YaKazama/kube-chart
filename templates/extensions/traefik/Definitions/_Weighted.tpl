{{- /*
  渲染 Weighted 字段片段。

  行为 (按 CRD schema 字段顺序):
    - services (Service array, 可选): 参与负载均衡的 Kubernetes Service 与/或 TraefikService 列表，可带权重。
    - sticky (Sticky, 可选): 是否启用粘性会话。

  边界:
    - 只输出 Weighted 的字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.definitions.weighted] 前缀；委托 base.* 时保留其自身前缀。

  入参: Weighted map。

  返回值: Weighted 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.definitions.weighted" (dict "services" (list (dict "name" "example"))) }}
*/ -}}
{{- define "traefik.definitions.weighted" -}}
  {{- /* services（Service array, 可选）: 参与负载均衡的 Kubernetes Service 与/或 TraefikService 列表，可带权重。 */ -}}
  {{- $_servicesParsed := include "base.get" (list . "services") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_servicesParsed) "true" }}
    {{- fail "[traefik.definitions.weighted] services: must be array type" }}
  {{- end }}
  {{- $services := list }}
  {{- range $index, $_item := $_servicesParsed }}
    {{- if kindIs "map" $_item }}
      {{- $_rendered := include "traefik.definitions.service" $_item | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
        {{- fail (printf "[traefik.definitions.weighted] services[%d]: traefik.definitions.service returned invalid YAML" $index) }}
      {{- end }}
      {{- if $_rendered }}
        {{- $services = mustAppend $services $_rendered }}
      {{- end }}

    {{- else if not (kindIs "invalid" $_item) }}
      {{- fail (printf "[traefik.definitions.weighted] services[%d]: must be object type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
  {{- end }}
  {{- if $services }}
    {{- include "base.field" (list "services" $services "base.slice") }}
  {{- end }}

  {{- /* sticky（Sticky, 可选）: 是否启用粘性会话。 */ -}}
  {{- $_stickyRaw := include "base.get" (list . "sticky") | trim }}
  {{- if $_stickyRaw }}
    {{- $_stickyParsed := $_stickyRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_stickyParsed) "true" }}
      {{- fail "[traefik.definitions.weighted] sticky: must be object type" }}
    {{- end }}
    {{- $_stickyRendered := include "traefik.definitions.sticky" $_stickyParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_stickyRendered) "true" }}
      {{- fail "[traefik.definitions.weighted] sticky: traefik.definitions.sticky returned invalid YAML" }}
    {{- end }}
    {{- if $_stickyRendered }}
      {{- include "base.field" (list "sticky" $_stickyRendered "base.map") }}
    {{- end }}
  {{- end }}
{{- end }}
