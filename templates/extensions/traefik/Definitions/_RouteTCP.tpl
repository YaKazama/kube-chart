{{- /*
  渲染 RouteTCP 字段片段。

  行为 (按 CRD schema 字段顺序):
    - match (string, 必填): 路由器的匹配规则。
    - middlewares (ObjectReference array, 可选): 对 MiddlewareTCP 资源的引用列表。
    - priority (integer, 可选): 路由器的优先级。
    - services (ServiceTCP array, 可选): TCP 服务列表。
    - syntax (string, 可选): 路由规则语法。已弃用：请改用 v3 语法重写路由规则。

  边界:
    - 只输出 RouteTCP 的字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.definitions.routeTCP] 前缀；委托 base.* 时保留其自身前缀。

  入参: RouteTCP map。

  返回值: RouteTCP 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.definitions.routeTCP" (dict "match" "example") }}
*/ -}}
{{- define "traefik.definitions.routeTCP" -}}
  {{- $_const := include "base.env" "" | fromYaml }}

  {{- /* match（string, 必填）: 路由器的匹配规则。 */ -}}
  {{- $match := include "base.string.normalize" (include "base.get" (list . "match")) | trim }}
  {{- if not $match }}
    {{- fail "[traefik.definitions.routeTCP] match: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "match" $match) }}

  {{- /* middlewares（ObjectReference array, 可选）: 对 MiddlewareTCP 资源的引用列表。 */ -}}
  {{- $_middlewaresParsed := include "base.get" (list . "middlewares") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_middlewaresParsed) "true" }}
    {{- fail "[traefik.definitions.routeTCP] middlewares: must be array type" }}
  {{- end }}
  {{- $middlewares := list }}
  {{- range $index, $_item := $_middlewaresParsed }}
    {{- if kindIs "map" $_item }}
      {{- $_rendered := include "traefik.definitions.objectReference" $_item | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
        {{- fail (printf "[traefik.definitions.routeTCP] middlewares[%d]: traefik.definitions.objectReference returned invalid YAML" $index) }}
      {{- end }}
      {{- if $_rendered }}
        {{- $middlewares = mustAppend $middlewares $_rendered }}
      {{- end }}

    {{- else if not (kindIs "invalid" $_item) }}
      {{- fail (printf "[traefik.definitions.routeTCP] middlewares[%d]: must be object type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
  {{- end }}
  {{- if $middlewares }}
    {{- include "base.field" (list "middlewares" $middlewares "base.slice") }}
  {{- end }}

  {{- /* priority（integer, 可选）: 路由器的优先级。 */ -}}
  {{- $_priorityRaw := include "base.get" (list . "priority" (dict "allowEmpty" false)) | trim }}
  {{- if $_priorityRaw }}
    {{- $_priorityScalar := include "base.scalar" $_priorityRaw | fromYaml }}
    {{- $_priorityText := $_priorityRaw }}
    {{- if mustRegexMatch $_const.TYPES.INT $_priorityRaw }}
      {{- $_priorityText = $_priorityRaw }}

    {{- else if eq $_priorityScalar.kind "string" }}
      {{- $_priorityText = trim $_priorityScalar.value }}

    {{- else if or (eq $_priorityScalar.kind "int") (eq $_priorityScalar.kind "int64") (eq $_priorityScalar.kind "float64") }}
      {{- $_priorityText = $_priorityScalar.value }}

    {{- else if ne $_priorityScalar.kind "invalid" }}
      {{- fail (printf "[traefik.definitions.routeTCP] priority: must be integer type, got '%s'" $_priorityScalar.kind) }}
    {{- end }}
    {{- if not (mustRegexMatch $_const.TYPES.INT $_priorityText) }}
      {{- fail (printf "[traefik.definitions.routeTCP] priority: must be integer type, got '%s'" $_priorityText) }}
    {{- end }}
    {{- $priority := int (include "base.signedInt" $_priorityText) }}
    {{- if gt $priority 9223372036854775000 }}
      {{- fail (printf "[traefik.definitions.routeTCP] priority: maximum is 9223372036854775000, got '%d'" $priority) }}
    {{- end }}
    {{- $_ := include "base.int.range" (list $priority nil 9223372036854775000) }}
    {{- include "base.field" (list "priority" $priority "base.int") }}
  {{- end }}

  {{- /* services（ServiceTCP array, 可选）: TCP 服务列表。 */ -}}
  {{- $_servicesParsed := include "base.get" (list . "services") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_servicesParsed) "true" }}
    {{- fail "[traefik.definitions.routeTCP] services: must be array type" }}
  {{- end }}
  {{- $services := list }}
  {{- range $index, $_item := $_servicesParsed }}
    {{- if kindIs "map" $_item }}
      {{- $_rendered := include "traefik.definitions.serviceTCP" $_item | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
        {{- fail (printf "[traefik.definitions.routeTCP] services[%d]: traefik.definitions.serviceTCP returned invalid YAML" $index) }}
      {{- end }}
      {{- if $_rendered }}
        {{- $services = mustAppend $services $_rendered }}
      {{- end }}

    {{- else if not (kindIs "invalid" $_item) }}
      {{- fail (printf "[traefik.definitions.routeTCP] services[%d]: must be object type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
  {{- end }}
  {{- if $services }}
    {{- include "base.field" (list "services" $services "base.slice") }}
  {{- end }}

  {{- /* syntax（string, 可选）: 路由规则语法。已弃用：请改用 v3 语法重写路由规则。 */ -}}
  {{- $syntaxAllows := list "v3" "v2" }}
  {{- $syntax := include "base.string.normalize" (include "base.get" (list . "syntax")) | trim }}
  {{- if $syntax }}
    {{- $syntax = include "base.string.enum" (list $syntax $syntaxAllows) }}
    {{- include "base.field" (list "syntax" $syntax "" $syntaxAllows) }}
  {{- end }}
{{- end }}
