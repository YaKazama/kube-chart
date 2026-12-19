{{- /*
  渲染 gateway.networking.k8s.io/v1 的 UDPRouteSpec。

  行为 (按 API 字段顺序):
    - parentRefs (ParentReference array，可选): 委托 extensions.gateway-api.definitions.parentReference，校验同一父资源的选择组合；空值按未设置省略。
    - useDefaultGateways (GatewayDefaultScope，可选): All 请求默认网关，None 或省略表示不请求。
    - rules (UDPRouteRule array，必填): 接受单条规则简写或单元素数组。
      - name (SectionName，可选): 规则名允许单个标签或点分标签，如 dns-udp、dns.example.com。
      - backendRefs (BackendRef array，必填): 委托 extensions.gateway-api.definitions.backendRef。

  边界: 非法类型、数量、引用、选择组合或枚举中断渲染。
  入参: 资源上下文 map，包含 spec。
  返回值: 不含 spec 键的 UDPRouteSpec YAML 字段片段。

  示例:
    {{- include "extensions.gateway-api.udpRouteSpec" (dict "spec" (dict "rules" "dns:53")) }}
*/ -}}
{{- define "extensions.gateway-api.udpRouteSpec" -}}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $spec := include "base.get" (list . "spec" (dict "required" true)) | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $spec) "true" }}
    {{- fail (printf "[extensions.gateway-api.udpRouteSpec] spec: %s" $spec.Error) }}
  {{- end }}

  {{- /* parentRefs（ParentReference array，可选）: 按输入顺序选择父资源及其分区。 */ -}}
  {{- $parents := include "base.get" (list $spec "parentRefs") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $parents) "true" }}
    {{- fail (printf "[extensions.gateway-api.udpRouteSpec] spec.parentRefs: %s" (mustFirst $parents)) }}
  {{- end }}
  {{- if gt (len $parents) 32 }}
    {{- fail "[extensions.gateway-api.udpRouteSpec] spec.parentRefs: expected at most 32 entries" }}
  {{- end }}
  {{- if $parents }}
    {{- $namespace := include "base.namespace" . }}
    {{- $seen := dict }}
    {{- $refs := list }}
    {{- range $_i, $_parent := $parents }}
      {{- $_text := include "extensions.gateway-api.definitions.parentReference" (dict "ref" $_parent) | trim }}
      {{- $_ref := fromYaml $_text }}
      {{- if eq (include "base.isFromYamlError" $_ref) "true" }}
        {{- fail (printf "[extensions.gateway-api.udpRouteSpec] spec.parentRefs[%d]: %s" $_i $_ref.Error) }}
      {{- end }}

      {{- $_group := "gateway.networking.k8s.io" }}
      {{- if hasKey $_ref "group" }}
        {{- $_group = $_ref.group }}
      {{- end }}
      {{- $_identity := mustToJson (list $_group (default "Gateway" $_ref.kind) (default $namespace $_ref.namespace) $_ref.name) }}
      {{- $_fields := mustToJson (list (hasKey $_ref "sectionName") (hasKey $_ref "port")) }}
      {{- $_selector := mustToJson (list $_ref.sectionName $_ref.port) }}
      {{- if not (hasKey $seen $_identity) }}
        {{- $_ := set $seen $_identity (dict "fields" $_fields "selectors" (dict)) }}
      {{- end }}
      {{- $_previous := get $seen $_identity }}
      {{- if ne $_previous.fields $_fields }}
        {{- fail (printf "[extensions.gateway-api.udpRouteSpec] spec.parentRefs[%d]: inconsistent use of sectionName and port for the same parent" $_i) }}
      {{- end }}
      {{- if hasKey $_previous.selectors $_selector }}
        {{- fail (printf "[extensions.gateway-api.udpRouteSpec] spec.parentRefs[%d]: duplicate parent selector" $_i) }}
      {{- end }}
      {{- $_ := set $_previous.selectors $_selector true }}
      {{- $refs = mustAppend $refs $_ref }}
    {{- end }}
    {{- include "base.field" (list "parentRefs" $refs "base.slice") }}
  {{- end }}

  {{- /* useDefaultGateways（GatewayDefaultScope，可选）: 选择默认网关的作用域。 */ -}}
  {{- $_scope := include "base.get" (list $spec "useDefaultGateways") }}
  {{- if or $_scope (hasKey $spec "useDefaultGateways") }}
    {{- $allowed := list "All" "None" }}
    {{- $scope := include "base.string.enum" (list (include "base.string.normalize" $_scope | trim) $allowed) }}
    {{- include "base.field" (list "useDefaultGateways" $scope "base.string" $allowed) }}
  {{- end }}

  {{- /* rules（UDPRouteRule array，必填）: 将单条转发规则归一化为单元素数组。 */ -}}
  {{- $_raw := include "base.get" (list $spec "rules" (dict "required" true)) }}
  {{- $_input := fromYaml (printf "rules:%s" (nindent 2 $_raw)) }}
  {{- if eq (include "base.isFromYamlError" $_input) "true" }}
    {{- fail (printf "[extensions.gateway-api.udpRouteSpec] spec.rules: %s" $_input.Error) }}
  {{- end }}
  {{- $short := kindIs "string" $_input.rules }}
  {{- $rule := dict }}
  {{- if $short }}
    {{- $value := include "base.string.normalize" $_raw | trim }}
    {{- $pattern := $const.GATEWAY.UDP_ROUTE.RULE }}
    {{- if not (mustRegexMatch $pattern $value) }}
      {{- fail "[extensions.gateway-api.udpRouteSpec] spec.rules: invalid rule or arrow" }}
    {{- end }}
    {{- $_name := mustRegexReplaceAll $pattern $value "$1" | trim }}
    {{- if $_name }}
      {{- $_ := set $rule "name" $_name }}
    {{- end }}
    {{- $_targets := mustRegexReplaceAll $pattern $value "$2" | trim }}
    {{- $_ := set $rule "backendRefs" (mustRegexSplit $const.SPLIT.COMMA $_targets -1) }}

  {{- else if and (kindIs "slice" $_input.rules) (eq (len $_input.rules) 1) (kindIs "map" (mustFirst $_input.rules)) }}
    {{- $rule = mustFirst $_input.rules }}

  {{- else }}
    {{- fail "[extensions.gateway-api.udpRouteSpec] spec.rules: expected a string or exactly one rule object" }}
  {{- end }}

  {{- $normalized := dict }}

  {{- /* name（SectionName，可选）: 指定转发规则的名称。 */ -}}
  {{- $_ruleName := include "base.get" (list $rule "name") }}
  {{- if or $_ruleName (hasKey $rule "name") }}
    {{- $name := include "base.string.normalize" $_ruleName | trim | lower }}
    {{- if or (gt (len $name) 253) (not (mustRegexMatch $const.GATEWAY.SECTION_NAME $name)) }}
      {{- fail "[extensions.gateway-api.udpRouteSpec] spec.rules[0].name: expected a DNS subdomain of 1 to 253 characters, e.g. dns-udp or dns.example.com" }}
    {{- end }}
    {{- $_ := set $normalized "name" $name }}
  {{- end }}

  {{- /* backendRefs（BackendRef array，必填）: 按输入顺序指定后端与相对权重。 */ -}}
  {{- $backends := include "base.get" (list $rule "backendRefs" (dict "required" true)) | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $backends) "true" }}
    {{- fail (printf "[extensions.gateway-api.udpRouteSpec] spec.rules[0].backendRefs: %s" (mustFirst $backends)) }}
  {{- end }}
  {{- if or (lt (len $backends) 1) (gt (len $backends) 16) }}
    {{- fail "[extensions.gateway-api.udpRouteSpec] spec.rules[0].backendRefs: expected 1 to 16 entries" }}
  {{- end }}
  {{- $refs := list }}
  {{- range $_i, $_backend := $backends }}
    {{- if and (not $short) (not (kindIs "map" $_backend)) }}
      {{- fail (printf "[extensions.gateway-api.udpRouteSpec] spec.rules[0].backendRefs[%d]: expected object" $_i) }}
    {{- end }}
    {{- $_text := include "extensions.gateway-api.definitions.backendRef" (dict "ref" $_backend) | trim }}
    {{- $_ref := fromYaml $_text }}
    {{- if eq (include "base.isFromYamlError" $_ref) "true" }}
      {{- fail (printf "[extensions.gateway-api.udpRouteSpec] spec.rules[0].backendRefs[%d]: %s" $_i $_ref.Error) }}
    {{- end }}
    {{- $refs = mustAppend $refs $_ref }}
  {{- end }}
  {{- $_ := set $normalized "backendRefs" $refs }}
  {{- include "base.field" (list "rules" (list $normalized) "base.slice") }}
{{- end }}
