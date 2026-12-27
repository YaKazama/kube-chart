{{- /*
  渲染 Chain 字段片段。

  行为 (按 CRD schema 字段顺序):
    - middlewares (MiddlewareRef array, 可选): 组成 chain 的 MiddlewareRef 列表。

  边界:
    - 只输出 Chain 的字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.definitions.chain] 前缀；委托 base.* 时保留其自身前缀。

  入参: Chain map。

  返回值: Chain 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.definitions.chain" (dict "middlewares" (list (dict "name" "example"))) }}
*/ -}}
{{- define "traefik.definitions.chain" -}}
  {{- /* middlewares（MiddlewareRef array, 可选）: 组成 chain 的 MiddlewareRef 列表。 */ -}}
  {{- $_middlewaresParsed := include "base.get" (list . "middlewares") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_middlewaresParsed) "true" }}
    {{- fail "[traefik.definitions.chain] middlewares: must be array type" }}
  {{- end }}
  {{- $middlewares := list }}
  {{- range $index, $_item := $_middlewaresParsed }}
    {{- if kindIs "map" $_item }}
      {{- $_rendered := include "traefik.definitions.middlewareRef" $_item | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
        {{- fail (printf "[traefik.definitions.chain] middlewares[%d]: traefik.definitions.middlewareRef returned invalid YAML" $index) }}
      {{- end }}
      {{- if $_rendered }}
        {{- $middlewares = mustAppend $middlewares $_rendered }}
      {{- end }}

    {{- else if not (kindIs "invalid" $_item) }}
      {{- fail (printf "[traefik.definitions.chain] middlewares[%d]: must be object type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
  {{- end }}
  {{- if $middlewares }}
    {{- include "base.field" (list "middlewares" $middlewares "base.slice") }}
  {{- end }}
{{- end }}
