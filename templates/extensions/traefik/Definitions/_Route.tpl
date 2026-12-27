{{- /*
  渲染 Route 字段片段。

  行为 (按 CRD schema 字段顺序):
    - kind (string, 可选): 所引用 Service 的类型（Service 或 TraefikService）。
    - match (string, 必填): 路由器的匹配规则。
    - middlewares (MiddlewareRef array, 可选): 对 Middleware 资源的引用列表。
    - observability (Observability, 可选): 路由器的可观测性配置。
    - priority (integer, 可选): 路由器的优先级。
    - respondingTimeouts (RespondingTimeouts, 可选): 响应客户端请求的超时配置。
    - services (Service array, 可选): 服务列表，可任意组合 TraefikService 与 Kubernetes Service 引用。
    - syntax (string, 可选): 路由规则语法。已弃用：请改用 v3 语法重写路由规则。

  边界:
    - 只输出 Route 的字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.definitions.route] 前缀；委托 base.* 时保留其自身前缀。

  入参: Route map。

  返回值: Route 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.definitions.route" (dict "match" "example") }}
*/ -}}
{{- define "traefik.definitions.route" -}}
  {{- $_const := include "base.env" "" | fromYaml }}

  {{- /* kind（string, 可选）: 所引用 Service 的类型（Service 或 TraefikService）。 */ -}}
  {{- $kindAllows := list "Rule" }}
  {{- $kind := include "base.string.normalize" (include "base.get" (list . "kind")) | trim }}
  {{- if $kind }}
    {{- $kind = include "base.string.enum" (list $kind $kindAllows) }}
    {{- include "base.field" (list "kind" $kind "" $kindAllows) }}
  {{- end }}

  {{- /* match（string, 必填）: 路由器的匹配规则。 */ -}}
  {{- $match := include "base.string.normalize" (include "base.get" (list . "match")) | trim }}
  {{- if not $match }}
    {{- fail "[traefik.definitions.route] match: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "match" $match) }}

  {{- /* middlewares（MiddlewareRef array, 可选）: 对 Middleware 资源的引用列表。 */ -}}
  {{- $_middlewaresParsed := include "base.get" (list . "middlewares") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_middlewaresParsed) "true" }}
    {{- fail "[traefik.definitions.route] middlewares: must be array type" }}
  {{- end }}
  {{- $middlewares := list }}
  {{- range $index, $_item := $_middlewaresParsed }}
    {{- if kindIs "map" $_item }}
      {{- $_rendered := include "traefik.definitions.middlewareRef" $_item | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
        {{- fail (printf "[traefik.definitions.route] middlewares[%d]: traefik.definitions.middlewareRef returned invalid YAML" $index) }}
      {{- end }}
      {{- if $_rendered }}
        {{- $middlewares = mustAppend $middlewares $_rendered }}
      {{- end }}

    {{- else if not (kindIs "invalid" $_item) }}
      {{- fail (printf "[traefik.definitions.route] middlewares[%d]: must be object type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
  {{- end }}
  {{- if $middlewares }}
    {{- include "base.field" (list "middlewares" $middlewares "base.slice") }}
  {{- end }}

  {{- /* observability（Observability, 可选）: 路由器的可观测性配置。 */ -}}
  {{- $_observabilityRaw := include "base.get" (list . "observability") | trim }}
  {{- if $_observabilityRaw }}
    {{- $_observabilityParsed := $_observabilityRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_observabilityParsed) "true" }}
      {{- fail "[traefik.definitions.route] observability: must be object type" }}
    {{- end }}
    {{- $_observabilityRendered := include "traefik.definitions.observability" $_observabilityParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_observabilityRendered) "true" }}
      {{- fail "[traefik.definitions.route] observability: traefik.definitions.observability returned invalid YAML" }}
    {{- end }}
    {{- if $_observabilityRendered }}
      {{- include "base.field" (list "observability" $_observabilityRendered "base.map") }}
    {{- end }}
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
      {{- fail (printf "[traefik.definitions.route] priority: must be integer type, got '%s'" $_priorityScalar.kind) }}
    {{- end }}
    {{- if not (mustRegexMatch $_const.TYPES.INT $_priorityText) }}
      {{- fail (printf "[traefik.definitions.route] priority: must be integer type, got '%s'" $_priorityText) }}
    {{- end }}
    {{- $priority := int (include "base.signedInt" $_priorityText) }}
    {{- if gt $priority 9223372036854775000 }}
      {{- fail (printf "[traefik.definitions.route] priority: maximum is 9223372036854775000, got '%d'" $priority) }}
    {{- end }}
    {{- $_ := include "base.int.range" (list $priority nil 9223372036854775000) }}
    {{- include "base.field" (list "priority" $priority "base.int") }}
  {{- end }}

  {{- /* respondingTimeouts（RespondingTimeouts, 可选）: 响应客户端请求的超时配置。 */ -}}
  {{- $_respondingTimeoutsRaw := include "base.get" (list . "respondingTimeouts") | trim }}
  {{- if $_respondingTimeoutsRaw }}
    {{- $_respondingTimeoutsParsed := $_respondingTimeoutsRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_respondingTimeoutsParsed) "true" }}
      {{- fail "[traefik.definitions.route] respondingTimeouts: must be object type" }}
    {{- end }}
    {{- $_respondingTimeoutsRendered := include "traefik.definitions.respondingTimeouts" $_respondingTimeoutsParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_respondingTimeoutsRendered) "true" }}
      {{- fail "[traefik.definitions.route] respondingTimeouts: traefik.definitions.respondingTimeouts returned invalid YAML" }}
    {{- end }}
    {{- if $_respondingTimeoutsRendered }}
      {{- include "base.field" (list "respondingTimeouts" $_respondingTimeoutsRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* services（Service array, 可选）: 服务列表，可任意组合 TraefikService 与 Kubernetes Service 引用。 */ -}}
  {{- $_servicesParsed := include "base.get" (list . "services") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_servicesParsed) "true" }}
    {{- fail "[traefik.definitions.route] services: must be array type" }}
  {{- end }}
  {{- $services := list }}
  {{- range $index, $_item := $_servicesParsed }}
    {{- if kindIs "map" $_item }}
      {{- $_rendered := include "traefik.definitions.service" $_item | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
        {{- fail (printf "[traefik.definitions.route] services[%d]: traefik.definitions.service returned invalid YAML" $index) }}
      {{- end }}
      {{- if $_rendered }}
        {{- $services = mustAppend $services $_rendered }}
      {{- end }}

    {{- else if not (kindIs "invalid" $_item) }}
      {{- fail (printf "[traefik.definitions.route] services[%d]: must be object type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
  {{- end }}
  {{- if $services }}
    {{- include "base.field" (list "services" $services "base.slice") }}
  {{- end }}

  {{- /* syntax（string, 可选）: 路由规则语法。已弃用：请改用 v3 语法重写路由规则。 */ -}}
  {{- $syntax := include "base.string.normalize" (include "base.get" (list . "syntax")) | trim }}
  {{- if $syntax }}
    {{- include "base.field" (list "syntax" $syntax) }}
  {{- end }}
{{- end }}
