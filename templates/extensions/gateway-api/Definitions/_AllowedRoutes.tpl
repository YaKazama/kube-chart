{{- /*
  渲染 gateway.networking.k8s.io/v1 的 AllowedRoutes 字段片段。

  行为 (按 API 字段顺序):
    - namespaces (RouteNamespaces，可选): 原生 RouteNamespaces 对象，委托 gateway-api.definitions.routeNamespaces 渲染；空对象或 null 时省略。
    - kinds (RouteGroupKind array，可选): 只接受原生对象数组，拒绝字符串简写、空对象与 null；每项委托 gateway-api.definitions.routeGroupKind，最多 8 项并保持输入顺序；空结果省略。

  边界: 只接收 AllowedRoutes 对象 map；字段类型、数组元素、数量或子模板输出非法时中断。
  入参: AllowedRoutes 对象 map，可包含 namespaces 与 kinds。
  返回值: 不含父键的 AllowedRoutes YAML 字段片段；全部字段为空时返回空内容。

  示例:
    {{- include "gateway-api.definitions.allowedRoutes" (dict "namespaces" (dict "from" "Same") "kinds" (list (dict "kind" "HTTPRoute"))) }}
*/ -}}
{{- define "gateway-api.definitions.allowedRoutes" -}}
  {{- /* namespaces（RouteNamespaces，可选）: 原生对象，委托 gateway-api.definitions.routeNamespaces；空对象或 null 省略。 */ -}}
  {{- $_namespacesRaw := include "base.get" (list . "namespaces") }}
  {{- $_namespacesParsed := dict }}
  {{- if ne (trim $_namespacesRaw) "" }}
    {{- $_namespacesParsed = $_namespacesRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_namespacesParsed) "true" }}
      {{- fail "[gateway-api.definitions.allowedRoutes] namespaces: must be object type" }}
    {{- end }}
    {{- if not (kindIs "map" $_namespacesParsed) }}
      {{- fail "[gateway-api.definitions.allowedRoutes] namespaces: must be object type" }}
    {{- end }}
  {{- else }}
    {{- $_namespacesPresent := or (and (hasKey . "namespaces") (ne (kindOf (get . "namespaces")) "invalid")) (and (hasKey . "namespacesAlias") (ne (kindOf (get . "namespacesAlias")) "invalid")) }}
    {{- if $_namespacesPresent }}
      {{- $_namespacesIsMap := or (and (hasKey . "namespaces") (kindIs "map" (get . "namespaces"))) (and (hasKey . "namespacesAlias") (kindIs "map" (get . "namespacesAlias"))) }}
      {{- if not $_namespacesIsMap }}
        {{- fail "[gateway-api.definitions.allowedRoutes] namespaces: must be object type" }}
      {{- end }}
    {{- end }}
  {{- end }}
  {{- $namespaces := dict }}
  {{- if $_namespacesParsed }}
    {{- $_namespacesRendered := include "gateway-api.definitions.routeNamespaces" $_namespacesParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_namespacesRendered) "true" }}
      {{- fail "[gateway-api.definitions.allowedRoutes] namespaces: gateway-api.definitions.routeNamespaces returned invalid YAML" }}
    {{- end }}
    {{- if $_namespacesRendered }}
      {{- $namespaces = $_namespacesRendered }}
    {{- end }}
  {{- end }}

  {{- /* kinds（RouteGroupKind array，可选）: 原生对象数组，最多 8 项并保持顺序。 */ -}}
  {{- $_kindsParsed := include "base.get" (list . "kinds") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_kindsParsed) "true" }}
    {{- fail "[gateway-api.definitions.allowedRoutes] kinds: must be array type" }}
  {{- end }}
  {{- $kinds := list }}
  {{- range $_i, $_item := $_kindsParsed }}
    {{- if kindIs "string" $_item }}
      {{- fail (printf "[gateway-api.definitions.allowedRoutes] kinds[%d]: expected object type, got 'string'" $_i) }}

    {{- else if kindIs "map" $_item }}
      {{- if not $_item }}
        {{- fail (printf "[gateway-api.definitions.allowedRoutes] kinds[%d]: object must not be empty" $_i) }}
      {{- end }}

    {{- else if kindIs "invalid" $_item }}
      {{- fail (printf "[gateway-api.definitions.allowedRoutes] kinds[%d]: expected object type, got 'null'" $_i) }}

    {{- else }}
      {{- fail (printf "[gateway-api.definitions.allowedRoutes] kinds[%d]: expected object type, got '%s'" $_i (kindOf $_item)) }}
    {{- end }}

    {{- $_rendered := include "gateway-api.definitions.routeGroupKind" $_item | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail (printf "[gateway-api.definitions.allowedRoutes] kinds[%d]: gateway-api.definitions.routeGroupKind returned invalid YAML" $_i) }}
    {{- end }}
    {{- if empty $_rendered }}
      {{- fail (printf "[gateway-api.definitions.allowedRoutes] kinds[%d]: gateway-api.definitions.routeGroupKind returned empty output" $_i) }}
    {{- end }}
    {{- $kinds = mustAppend $kinds $_rendered }}
  {{- end }}
  {{- if gt (len $kinds) 8 }}
    {{- fail "[gateway-api.definitions.allowedRoutes] kinds: expected at most 8 entries" }}
  {{- end }}

  {{- if $namespaces }}
    {{- include "base.field" (list "namespaces" $namespaces "base.map") }}
  {{- end }}
  {{- if $kinds }}
    {{- include "base.field" (list "kinds" $kinds "base.slice") }}
  {{- end }}
{{- end }}
