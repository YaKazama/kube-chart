{{- /*
  渲染 IngressRouteTCPSpec 字段片段。

  行为 (按 CRD schema 字段顺序):
    - entryPoints (string array, 可选): 要绑定的 entry point 名称列表；entry point 需在静态配置中定义。
    - ingressClassName (string, 可选): IngressClass 集群资源的名称。
    - routes (RouteTCP array, 必填): 路由列表。
    - tls (TLS, 可选): TLS 配置。

  边界:
    - 只输出 IngressRouteTCP 的 Spec 字段片段，不输出 apiVersion、kind、metadata 与 status；未知字段忽略。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.tcp.ingressRouteTCPSpec] 前缀；委托 base.* 或 traefik.definitions.* 时保留其自身前缀。

  入参: IngressRouteTCPSpec 的字段上下文 map（不包含 spec 外层键）。

  返回值: IngressRouteTCPSpec 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.tcp.ingressRouteTCPSpec" (dict "routes" (list (dict "match" "example"))) }}
*/ -}}
{{- define "traefik.tcp.ingressRouteTCPSpec" -}}
  {{- /* entryPoints（string array, 可选）: 要绑定的 entry point 名称列表；entry point 需在静态配置中定义。 */ -}}
  {{- $_entryPointsParsed := include "base.get" (list . "entryPoints") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_entryPointsParsed) "true" }}
    {{- fail "[traefik.tcp.ingressRouteTCPSpec] entryPoints: must be array type" }}
  {{- end }}
  {{- $entryPoints := list }}
  {{- range $index, $_item := $_entryPointsParsed }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail (printf "[traefik.tcp.ingressRouteTCPSpec] entryPoints[%d]: must be string type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
    {{- $entryPoints = mustAppend $entryPoints (trim $_item) }}
  {{- end }}
  {{- if $entryPoints }}
    {{- include "base.field" (list "entryPoints" $entryPoints "base.slice") }}
  {{- end }}

  {{- /* ingressClassName（string, 可选）: IngressClass 集群资源的名称。 */ -}}
  {{- $ingressClassName := include "base.string.normalize" (include "base.get" (list . "ingressClassName")) | trim }}
  {{- if $ingressClassName }}
    {{- include "base.field" (list "ingressClassName" $ingressClassName) }}
  {{- end }}

  {{- /* routes（RouteTCP array, 必填）: 路由列表。 */ -}}
  {{- $_routesParsed := include "base.get" (list . "routes") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_routesParsed) "true" }}
    {{- fail "[traefik.tcp.ingressRouteTCPSpec] routes: must be array type" }}
  {{- end }}
  {{- $routes := list }}
  {{- range $index, $_item := $_routesParsed }}
    {{- if kindIs "map" $_item }}
      {{- $_rendered := include "traefik.definitions.routeTCP" $_item | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
        {{- fail (printf "[traefik.tcp.ingressRouteTCPSpec] routes[%d]: traefik.definitions.routeTCP returned invalid YAML" $index) }}
      {{- end }}
      {{- if $_rendered }}
        {{- $routes = mustAppend $routes $_rendered }}
      {{- end }}

    {{- else if not (kindIs "invalid" $_item) }}
      {{- fail (printf "[traefik.tcp.ingressRouteTCPSpec] routes[%d]: must be object type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
  {{- end }}
  {{- if not $routes }}
    {{- fail "[traefik.tcp.ingressRouteTCPSpec] routes: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "routes" $routes "base.slice") }}

  {{- /* tls（TLS, 可选）: 四层 / TCP 路由上的 TLS 配置。 */ -}}
  {{- $_tlsRaw := include "base.get" (list . "tls") | trim }}
  {{- if $_tlsRaw }}
    {{- $_tlsParsed := $_tlsRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_tlsParsed) "true" }}
      {{- fail "[traefik.tcp.ingressRouteTCPSpec] tls: must be object type" }}
    {{- end }}
    {{- $_tlsRendered := include "traefik.definitions.ingressRouteTCPTLS" $_tlsParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_tlsRendered) "true" }}
      {{- fail "[traefik.tcp.ingressRouteTCPSpec] tls: traefik.definitions.ingressRouteTCPTLS returned invalid YAML" }}
    {{- end }}
    {{- if $_tlsRendered }}
      {{- include "base.field" (list "tls" $_tlsRendered "base.map") }}
    {{- end }}
  {{- end }}
{{- end }}
