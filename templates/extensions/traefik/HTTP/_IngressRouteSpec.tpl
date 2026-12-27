{{- /*
  渲染 IngressRouteSpec 字段片段。

  行为 (按 CRD schema 字段顺序):
    - entryPoints (string array, 可选): 要绑定的 entry point 名称列表；entry point 需在静态配置中定义。
    - ingressClassName (string, 可选): IngressClass 集群资源的名称。
    - parentRefs (IngressRouteRef array, 可选): 多层路由时引用的父 IngressRoute 资源；设置后当前 IngressRoute 的 router 会成为父级 router 的子节点。
    - routes (Route array, 必填): 路由列表。
    - tls (TLS, 可选): TLS 配置。

  边界:
    - 只输出 IngressRoute 的 Spec 字段片段，不输出 apiVersion、kind、metadata 与 status；未知字段忽略。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.http.ingressRouteSpec] 前缀；委托 base.* 或 traefik.definitions.* 时保留其自身前缀。

  入参: IngressRouteSpec 的字段上下文 map（不包含 spec 外层键）。

  返回值: IngressRouteSpec 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.http.ingressRouteSpec" (dict "routes" (list (dict "match" "example"))) }}
*/ -}}
{{- define "traefik.http.ingressRouteSpec" -}}
  {{- /* entryPoints（string array, 可选）: 要绑定的 entry point 名称列表；entry point 需在静态配置中定义。 */ -}}
  {{- $_entryPointsParsed := include "base.get" (list . "entryPoints") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_entryPointsParsed) "true" }}
    {{- fail "[traefik.http.ingressRouteSpec] entryPoints: must be array type" }}
  {{- end }}
  {{- $entryPoints := list }}
  {{- range $index, $_item := $_entryPointsParsed }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail (printf "[traefik.http.ingressRouteSpec] entryPoints[%d]: must be string type, got '%s'" $index (kindOf $_item)) }}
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

  {{- /* parentRefs（IngressRouteRef array, 可选）: 多层路由时引用的父 IngressRoute 资源；设置后当前 IngressRoute 的 router 会成为父级 router 的子节点。 */ -}}
  {{- $_parentRefsParsed := include "base.get" (list . "parentRefs") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_parentRefsParsed) "true" }}
    {{- fail "[traefik.http.ingressRouteSpec] parentRefs: must be array type" }}
  {{- end }}
  {{- $parentRefs := list }}
  {{- range $index, $_item := $_parentRefsParsed }}
    {{- if kindIs "map" $_item }}
      {{- $_rendered := include "traefik.definitions.ingressRouteRef" $_item | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
        {{- fail (printf "[traefik.http.ingressRouteSpec] parentRefs[%d]: traefik.definitions.ingressRouteRef returned invalid YAML" $index) }}
      {{- end }}
      {{- if $_rendered }}
        {{- $parentRefs = mustAppend $parentRefs $_rendered }}
      {{- end }}

    {{- else if not (kindIs "invalid" $_item) }}
      {{- fail (printf "[traefik.http.ingressRouteSpec] parentRefs[%d]: must be object type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
  {{- end }}
  {{- if $parentRefs }}
    {{- include "base.field" (list "parentRefs" $parentRefs "base.slice") }}
  {{- end }}

  {{- /* routes（Route array, 必填）: 路由列表。 */ -}}
  {{- $_routesParsed := include "base.get" (list . "routes") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_routesParsed) "true" }}
    {{- fail "[traefik.http.ingressRouteSpec] routes: must be array type" }}
  {{- end }}
  {{- $routes := list }}
  {{- range $index, $_item := $_routesParsed }}
    {{- if kindIs "map" $_item }}
      {{- $_rendered := include "traefik.definitions.route" $_item | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
        {{- fail (printf "[traefik.http.ingressRouteSpec] routes[%d]: traefik.definitions.route returned invalid YAML" $index) }}
      {{- end }}
      {{- if $_rendered }}
        {{- $routes = mustAppend $routes $_rendered }}
      {{- end }}

    {{- else if not (kindIs "invalid" $_item) }}
      {{- fail (printf "[traefik.http.ingressRouteSpec] routes[%d]: must be object type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
  {{- end }}
  {{- if not $routes }}
    {{- fail "[traefik.http.ingressRouteSpec] routes: required field is missing or empty" }}
  {{- end }}
  {{- if gt (len $routes) 100000 }}
    {{- fail (printf "[traefik.http.ingressRouteSpec] routes: must contain at most 100000 items, got '%d'" (len $routes)) }}
  {{- end }}
  {{- include "base.field" (list "routes" $routes "base.slice") }}

  {{- /* tls（TLS, 可选）: TLS 配置。 */ -}}
  {{- $_tlsRaw := include "base.get" (list . "tls") | trim }}
  {{- if $_tlsRaw }}
    {{- $_tlsParsed := $_tlsRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_tlsParsed) "true" }}
      {{- fail "[traefik.http.ingressRouteSpec] tls: must be object type" }}
    {{- end }}
    {{- $_tlsRendered := include "traefik.definitions.ingressRouteTLS" $_tlsParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_tlsRendered) "true" }}
      {{- fail "[traefik.http.ingressRouteSpec] tls: traefik.definitions.ingressRouteTLS returned invalid YAML" }}
    {{- end }}
    {{- if $_tlsRendered }}
      {{- include "base.field" (list "tls" $_tlsRendered "base.map") }}
    {{- end }}
  {{- end }}
{{- end }}
