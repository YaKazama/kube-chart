{{- /*
  渲染 gateway.networking.k8s.io/v1 的 UDPRouteSpec。

  行为 (按 API 字段顺序):
    - parentRefs (ParentReference array，可选): 委托 gateway-api.definitions.parentReference，校验同一父资源的选择组合。
    - useDefaultGateways (GatewayDefaultScope，可选): All 请求默认网关，None 或省略表示不请求。
    - rules (UDPRouteRule array，必填): 接受单条规则简写或单元素数组。
      - name (SectionName，可选): 规则名允许单个标签或点分标签，如 dns-udp、dns.example.com。
      - backendRefs (BackendRef array，必填): 委托 gateway-api.definitions.backendRef。

  边界: 非法类型、数量、引用、选择组合或枚举中断渲染。
  入参: 资源上下文 map，包含 spec 及顶层身份 _rkind。
  返回值: 不含 spec 键的 UDPRouteSpec YAML 字段片段。

  示例:
    {{- include "gateway-api.routing.udpRouteSpec" (dict "_rkind" "UDPRoute" "spec" (dict "rules" "dns:53")) }}
*/ -}}
{{- define "gateway-api.routing.udpRouteSpec" -}}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $rkind := include "base.get" (list . "_rkind" (dict "alias" false)) }}
  {{- $spec := include "base.get" (list . "spec" (dict "required" true)) | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $spec) "true" }}
    {{- fail (printf "[gateway-api.routing.udpRouteSpec] spec: %s" $spec.Error) }}
  {{- end }}

  {{- /* parentRefs（ParentReference array，可选）: 按输入顺序选择父资源及其分区。 */ -}}
  {{- $parents := include "base.get" (list $spec "parentRefs") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $parents) "true" }}
    {{- fail (printf "[gateway-api.routing.udpRouteSpec] spec.parentRefs: %s" (mustFirst $parents)) }}
  {{- end }}
  {{- /* base.get 跳过空字符串，仅在没有生效的父引用时检查原字段。 */ -}}
  {{- if and (not $parents) (deepEqual (index $spec "parentRefs") "") }}
    {{- fail "[gateway-api.routing.udpRouteSpec] spec.parentRefs: expected an array, got an empty string" }}
  {{- end }}
  {{- if gt (len $parents) 32 }}
    {{- fail "[gateway-api.routing.udpRouteSpec] spec.parentRefs: expected at most 32 entries" }}
  {{- end }}
  {{- if $parents }}
    {{- $namespace := include "base.namespace" . }}
    {{- $seen := dict }}
    {{- $refs := list }}
    {{- $items := list }}
    {{- range $_i, $_parent := $parents }}
      {{- $_text := include "gateway-api.definitions.parentReference" (dict "ref" $_parent "_rkind" $rkind) | trim }}
      {{- $_ref := fromYaml $_text }}
      {{- if eq (include "base.isFromYamlError" $_ref) "true" }}
        {{- fail (printf "[gateway-api.routing.udpRouteSpec] spec.parentRefs[%d]: %s" $_i $_ref.Error) }}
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
        {{- fail (printf "[gateway-api.routing.udpRouteSpec] spec.parentRefs[%d]: inconsistent use of sectionName and port for the same parent" $_i) }}
      {{- end }}
      {{- if hasKey $_previous.selectors $_selector }}
        {{- fail (printf "[gateway-api.routing.udpRouteSpec] spec.parentRefs[%d]: duplicate parent selector" $_i) }}
      {{- end }}
      {{- $_ := set $_previous.selectors $_selector true }}
      {{- $refs = mustAppend $refs $_ref }}
      {{- $items = mustAppend $items (printf "- %s" (indent 2 $_text | trim)) }}
    {{- end }}

    {{- $_field := include "base.field" (list "parentRefs" $refs "base.slice") | trim }}
    {{- mustFirst (splitList "\n" $_field) | nindent 0 }}
    {{- join "\n" $items | nindent 2 }}
  {{- end }}

  {{- /* useDefaultGateways（GatewayDefaultScope，可选）: 选择默认网关的作用域。 */ -}}
  {{- $_scope := include "base.get" (list $spec "useDefaultGateways") }}
  {{- if or $_scope (hasKey $spec "useDefaultGateways") }}
    {{- $scope := include "base.string.normalize" $_scope | trim }}
    {{- $allowed := list "All" "None" }}
    {{- if not (mustRegexMatch $const.GATEWAY.UDP_ROUTE.DEFAULT_GATEWAYS $scope) }}
      {{- fail (printf "[gateway-api.routing.udpRouteSpec] spec.useDefaultGateways: invalid value %q. Valid values: %s" $scope (join ", " $allowed)) }}
    {{- end }}
    {{- $scope = include "base.string.enum" (list $scope $allowed) }}
    {{- include "base.field" (list "useDefaultGateways" $scope "base.string" $allowed) }}
  {{- end }}

  {{- /* rules（UDPRouteRule array，必填）: 将单条转发规则归一化为单元素数组。 */ -}}
  {{- $_raw := include "base.get" (list $spec "rules" (dict "required" true)) }}
  {{- $_input := fromYaml (printf "rules:%s" (nindent 2 $_raw)) }}
  {{- if eq (include "base.isFromYamlError" $_input) "true" }}
    {{- fail (printf "[gateway-api.routing.udpRouteSpec] spec.rules: %s" $_input.Error) }}
  {{- end }}
  {{- $short := kindIs "string" $_input.rules }}
  {{- $rule := dict }}
  {{- if $short }}
    {{- $value := include "base.string.normalize" $_raw | trim }}
    {{- $pattern := $const.GATEWAY.UDP_ROUTE.RULE }}
    {{- if not (mustRegexMatch $pattern $value) }}
      {{- fail "[gateway-api.routing.udpRouteSpec] spec.rules: invalid rule or arrow" }}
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
    {{- fail "[gateway-api.routing.udpRouteSpec] spec.rules: expected a string or exactly one rule object" }}
  {{- end }}

  {{- /* name（SectionName，可选）: 指定转发规则的名称。 */ -}}
  {{- $ruleText := "" }}
  {{- $_ruleName := include "base.get" (list $rule "name") }}
  {{- if or $_ruleName (hasKey $rule "name") }}
    {{- $name := include "base.string.normalize" $_ruleName | trim | lower }}
    {{- if or (gt (len $name) 253) (not (mustRegexMatch $const.GATEWAY.SECTION_NAME $name)) }}
      {{- fail "[gateway-api.routing.udpRouteSpec] spec.rules[0].name: expected a DNS subdomain of 1 to 253 characters, e.g. dns-udp or dns.example.com" }}
    {{- end }}
    {{- $ruleText = include "base.field" (list "name" (quote $name) "base.rawString") }}
  {{- end }}

  {{- /* backendRefs（BackendRef array，必填）: 按输入顺序指定后端与相对权重。 */ -}}
  {{- $backends := include "base.get" (list $rule "backendRefs" (dict "required" true)) | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $backends) "true" }}
    {{- fail (printf "[gateway-api.routing.udpRouteSpec] spec.rules[0].backendRefs: %s" (mustFirst $backends)) }}
  {{- end }}
  {{- if or (lt (len $backends) 1) (gt (len $backends) 16) }}
    {{- fail "[gateway-api.routing.udpRouteSpec] spec.rules[0].backendRefs: expected 1 to 16 entries" }}
  {{- end }}
  {{- $refs := list }}
  {{- $items := list }}
  {{- range $_i, $_backend := $backends }}
    {{- if and (not $short) (not (kindIs "map" $_backend)) }}
      {{- fail (printf "[gateway-api.routing.udpRouteSpec] spec.rules[0].backendRefs[%d]: expected object" $_i) }}
    {{- end }}
    {{- $_text := include "gateway-api.definitions.backendRef" (dict "ref" $_backend "_rkind" $rkind) | trim }}
    {{- $_ref := fromYaml $_text }}
    {{- if eq (include "base.isFromYamlError" $_ref) "true" }}
      {{- fail (printf "[gateway-api.routing.udpRouteSpec] spec.rules[0].backendRefs[%d]: %s" $_i $_ref.Error) }}
    {{- end }}
    {{- $refs = mustAppend $refs $_ref }}
    {{- $items = mustAppend $items (printf "- %s" (indent 2 $_text | trim)) }}
  {{- end }}
  {{- $_field := include "base.field" (list "backendRefs" $refs "base.slice") | trim }}
  {{- $ruleText = printf "%s\n%s%s" $ruleText (mustFirst (splitList "\n" $_field)) (join "\n" $items | nindent 2) | trim }}
  {{- $_rendered := fromYaml $ruleText }}
  {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
    {{- fail (printf "[gateway-api.routing.udpRouteSpec] spec.rules[0]: %s" $_rendered.Error) }}
  {{- end }}
  {{- $_rulesField := include "base.field" (list "rules" (list $_rendered) "base.slice") | trim }}
  {{- mustFirst (splitList "\n" $_rulesField) | nindent 0 }}
  {{- printf "- %s" (indent 2 $ruleText | trim) | nindent 2 }}
{{- end }}
