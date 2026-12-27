{{- /*
  渲染 GrpcWeb 字段片段。

  行为 (按 CRD schema 字段顺序):
    - allowOrigins (string array, 可选): 允许的来源列表，可为通配符 `*`。

  边界:
    - 只输出 GrpcWeb 的字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.definitions.grpcWeb] 前缀；委托 base.* 时保留其自身前缀。

  入参: GrpcWeb map。

  返回值: GrpcWeb 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.definitions.grpcWeb" (dict "allowOrigins" (list "example")) }}
*/ -}}
{{- define "traefik.definitions.grpcWeb" -}}
  {{- /* allowOrigins（string array, 可选）: 允许的来源列表，可为通配符 `*`。 */ -}}
  {{- $_allowOriginsParsed := include "base.get" (list . "allowOrigins") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_allowOriginsParsed) "true" }}
    {{- fail "[traefik.definitions.grpcWeb] allowOrigins: must be array type" }}
  {{- end }}
  {{- $allowOrigins := list }}
  {{- range $index, $_item := $_allowOriginsParsed }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail (printf "[traefik.definitions.grpcWeb] allowOrigins[%d]: must be string type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
    {{- $allowOrigins = mustAppend $allowOrigins (trim $_item) }}
  {{- end }}
  {{- if $allowOrigins }}
    {{- include "base.field" (list "allowOrigins" $allowOrigins "base.slice") }}
  {{- end }}
{{- end }}
