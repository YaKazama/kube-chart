{{- /*
  渲染 gateway.networking.k8s.io/v1 的 TLSRouteSpec。

  行为 (按 API 字段顺序):
    - parentRefs (ParentReference array，可选): 接受 ParentReference 对象或字符串简写，委托 gateway-api.definitions.parentReference，校验同一父资源的选择组合；重复选择器去重并保留首次出现；拒绝空白字符串、空对象与 null；空值按未设置省略；最多 32 项。
    - useDefaultGateways (GatewayDefaultScope，可选): All 请求默认网关，None 或省略表示不请求；只接受 All 与 None，输入不区分大小写并归一化为官方值，缺失或 null 时省略，空字符串、仅空白字符串、非法值或无效类型中断。
    - hostnames (Hostname array，必填): 1～1024 项 SNI 主机名，拒绝空白字符串、空对象与 null，归一化为小写、去重并校验通配符前缀与 DNS 域名格式。
    - rules (TLSRouteRule array，必填): 接受单条规则简写或单元素数组；归一化后固定输出单条规则。
      - name (SectionName，可选): 规则名允许单个标签或点分标签，如 tls、tls.example.com。
      - backendRefs (BackendRef array，必填): 1～16 项；字符串简写或对象元素归一化后委托 gateway-api.definitions.backendRef，拒绝空白字符串、空对象与 null，去重后 1～16 项。

  边界: 非法类型、数量、引用、选择组合、枚举或数组元素为空白字符串/空对象/null 中断渲染。
  入参: 上下文 map，TLSRouteSpec 字段直接位于 `.`，与 ObjectMeta 字段同层；可包含 parentRefs、useDefaultGateways、hostnames 与 rules。
  返回值: TLSRouteSpec YAML 字段片段。

  示例:
    {{- include "gateway-api.routing.tlsRouteSpec" (dict "hostnames" (list "tls.example.com") "rules" "tls:443") }}
*/ -}}
{{- define "gateway-api.routing.tlsRouteSpec" -}}
  {{- $const := include "base.env" "" | fromYaml }}

  {{- /* parentRefs（ParentReference array，可选）: 接受 ParentReference 对象或字符串简写，拒绝空白字符串、空对象与 null，去重后最多 32 项；同一父资源的选择字段使用不一致时中断。 */ -}}
  {{- $_parents := include "base.get" (list . "parentRefs") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_parents) "true" }}
    {{- fail (printf "[gateway-api.routing.tlsRouteSpec] parentRefs: %s" (mustFirst $_parents)) }}
  {{- end }}
  {{- $parentRefs := list }}
  {{- if $_parents }}
    {{- $namespace := include "base.namespace" . }}
    {{- $seen := dict }}
    {{- range $_i, $_parent := $_parents }}
      {{- if kindIs "string" $_parent }}
        {{- if not (trim $_parent) }}
          {{- fail (printf "[gateway-api.routing.tlsRouteSpec] parentRefs[%d]: must not be empty" $_i) }}
        {{- end }}
        {{- $_parent = include "gateway-api.definitions.parentReference.normalize" (dict "key" (printf "parentRefs[%d]" $_i) "value" $_parent) | fromYaml }}
        {{- if eq (include "base.isFromYamlError" $_parent) "true" }}
          {{- fail (printf "[gateway-api.routing.tlsRouteSpec] parentRefs[%d]: gateway-api.definitions.parentReference.normalize returned invalid YAML" $_i) }}
        {{- end }}

      {{- else if kindIs "map" $_parent }}
        {{- if not $_parent }}
          {{- fail (printf "[gateway-api.routing.tlsRouteSpec] parentRefs[%d]: object must not be empty" $_i) }}
        {{- end }}

      {{- else if kindIs "invalid" $_parent }}
        {{- fail (printf "[gateway-api.routing.tlsRouteSpec] parentRefs[%d]: must not be null" $_i) }}

      {{- else }}
        {{- fail (printf "[gateway-api.routing.tlsRouteSpec] parentRefs[%d]: expected object or string type, got '%s'" $_i (kindOf $_parent)) }}
      {{- end }}

      {{- $_ref := include "gateway-api.definitions.parentReference" $_parent | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_ref) "true" }}
        {{- fail (printf "[gateway-api.routing.tlsRouteSpec] parentRefs[%d]: gateway-api.definitions.parentReference returned invalid YAML" $_i) }}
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
      {{- $_seen := get $seen $_identity }}
      {{- if ne $_seen.fields $_fields }}
        {{- fail (printf "[gateway-api.routing.tlsRouteSpec] parentRefs[%d]: inconsistent use of sectionName and port for the same parent" $_i) }}
      {{- end }}
      {{- if hasKey $_seen.selectors $_selector }}
        {{- continue }}
      {{- end }}
      {{- $_ := set $_seen.selectors $_selector true }}
      {{- $parentRefs = mustAppend $parentRefs $_ref }}
    {{- end }}
  {{- end }}
  {{- $parentRefs = mustUniq $parentRefs }}
  {{- if gt (len $parentRefs) 32 }}
    {{- fail "[gateway-api.routing.tlsRouteSpec] parentRefs: expected at most 32 entries" }}
  {{- end }}
  {{- if $parentRefs }}
    {{- include "base.field" (list "parentRefs" $parentRefs "base.slice") }}
  {{- end }}

  {{- /* useDefaultGateways（GatewayDefaultScope，可选）: 选择默认网关的作用域。 */ -}}
  {{- $_scopeRaw := include "base.get" (list . "useDefaultGateways" (dict "allowEmpty" false)) }}
  {{- if $_scopeRaw }}
    {{- $allowed := list "All" "None" }}
    {{- $scope := include "base.string.enum" (list (include "base.string.normalize" $_scopeRaw | trim) $allowed) }}
    {{- include "base.field" (list "useDefaultGateways" $scope "base.string" $allowed) }}
  {{- end }}

  {{- /* hostnames（Hostname array，必填）: 拒绝空白字符串、空对象与 null，归一化为小写 SNI 主机名，去重后校验通配符前缀与 DNS 域名格式，并拒绝 IPv4 地址。 */ -}}
  {{- $_hostnames := include "base.get" (list . "hostnames" (dict "required" true)) | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_hostnames) "true" }}
    {{- fail (printf "[gateway-api.routing.tlsRouteSpec] hostnames: %s" (mustFirst $_hostnames)) }}
  {{- end }}
  {{- $hostnames := list }}
  {{- range $_i, $_hostname := $_hostnames }}
    {{- if not (kindIs "string" $_hostname) }}
      {{- fail (printf "[gateway-api.routing.tlsRouteSpec] hostnames[%d]: expected string" $_i) }}
    {{- end }}
    {{- $hostname := lower (trim $_hostname) }}
    {{- if not $hostname }}
      {{- fail (printf "[gateway-api.routing.tlsRouteSpec] hostnames[%d]: must not be empty" $_i) }}
    {{- end }}
    {{- if or (gt (len $hostname) 253) (not (mustRegexMatch $const.GATEWAY.HOSTNAME $hostname)) }}
      {{- fail (printf "[gateway-api.routing.tlsRouteSpec] hostnames[%d]: expected an SNI hostname up to 253 characters, e.g. example.com or *.example.com" $_i) }}
    {{- end }}
    {{- if mustRegexMatch $const.NET.IPV4 $hostname }}
      {{- fail (printf "[gateway-api.routing.tlsRouteSpec] hostnames[%d]: IP addresses are not allowed" $_i) }}
    {{- end }}
    {{- $hostnames = mustAppend $hostnames $hostname }}
  {{- end }}
  {{- $hostnames = mustUniq $hostnames }}
  {{- if or (lt (len $hostnames) 1) (gt (len $hostnames) 1024) }}
    {{- fail "[gateway-api.routing.tlsRouteSpec] hostnames: expected 1 to 1024 entries" }}
  {{- end }}
  {{- include "base.field" (list "hostnames" $hostnames "base.slice") }}

  {{- /* rules（TLSRouteRule array，必填）: 将单条转发规则归一化为单元素数组。 */ -}}
  {{- $_raw := include "base.get" (list . "rules" (dict "required" true)) }}
  {{- $_input := fromYaml (printf "rules:%s" (nindent 2 $_raw)) }}
  {{- if eq (include "base.isFromYamlError" $_input) "true" }}
    {{- fail (printf "[gateway-api.routing.tlsRouteSpec] rules: %s" $_input.Error) }}
  {{- end }}
  {{- $short := kindIs "string" $_input.rules }}
  {{- $rule := dict }}
  {{- if $short }}
    {{- $value := include "base.string.normalize" $_raw | trim }}
    {{- $pattern := $const.GATEWAY.TLS_ROUTE.RULE }}
    {{- if not (mustRegexMatch $pattern $value) }}
      {{- fail "[gateway-api.routing.tlsRouteSpec] rules: invalid rule or arrow" }}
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
    {{- fail "[gateway-api.routing.tlsRouteSpec] rules: expected a string or exactly one rule object" }}
  {{- end }}

  {{- $normalized := dict }}

  {{- /* name（SectionName，可选）: 指定转发规则的名称。 */ -}}
  {{- $_ruleName := include "base.get" (list $rule "name") }}
  {{- if or $_ruleName (hasKey $rule "name") }}
    {{- $name := include "base.string.normalize" $_ruleName | trim | lower }}
    {{- if or (gt (len $name) 253) (not (mustRegexMatch $const.GATEWAY.SECTION_NAME $name)) }}
      {{- fail "[gateway-api.routing.tlsRouteSpec] rules[0].name: expected a DNS subdomain of 1 to 253 characters, e.g. tls or tls.example.com" }}
    {{- end }}
    {{- $_ := set $normalized "name" $name }}
  {{- end }}

  {{- /* backendRefs（BackendRef array，必填）: 规则简写中的后端字符串先归一化；数组写法只接受对象；拒绝空白字符串、空对象与 null，去重后 1～16 项。 */ -}}
  {{- $_backends := include "base.get" (list $rule "backendRefs" (dict "required" true)) | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_backends) "true" }}
    {{- fail (printf "[gateway-api.routing.tlsRouteSpec] rules[0].backendRefs: %s" (mustFirst $_backends)) }}
  {{- end }}
  {{- $backendRefs := list }}
  {{- range $_i, $_backend := $_backends }}
    {{- if kindIs "string" $_backend }}
      {{- if not $short }}
        {{- fail (printf "[gateway-api.routing.tlsRouteSpec] rules[0].backendRefs[%d]: expected object" $_i) }}
      {{- end }}
      {{- if not (trim $_backend) }}
        {{- fail (printf "[gateway-api.routing.tlsRouteSpec] rules[0].backendRefs[%d]: must not be empty" $_i) }}
      {{- end }}
      {{- $_backend = include "gateway-api.definitions.backendRef.normalize" (dict "key" (printf "rules[0].backendRefs[%d]" $_i) "value" $_backend) | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_backend) "true" }}
        {{- fail (printf "[gateway-api.routing.tlsRouteSpec] rules[0].backendRefs[%d]: gateway-api.definitions.backendRef.normalize returned invalid YAML" $_i) }}
      {{- end }}

    {{- else if kindIs "map" $_backend }}
      {{- if not $_backend }}
        {{- fail (printf "[gateway-api.routing.tlsRouteSpec] rules[0].backendRefs[%d]: object must not be empty" $_i) }}
      {{- end }}

    {{- else if kindIs "invalid" $_backend }}
      {{- fail (printf "[gateway-api.routing.tlsRouteSpec] rules[0].backendRefs[%d]: must not be null" $_i) }}

    {{- else }}
      {{- fail (printf "[gateway-api.routing.tlsRouteSpec] rules[0].backendRefs[%d]: expected object" $_i) }}
    {{- end }}

    {{- $_ref := include "gateway-api.definitions.backendRef" $_backend | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_ref) "true" }}
      {{- fail (printf "[gateway-api.routing.tlsRouteSpec] rules[0].backendRefs[%d]: gateway-api.definitions.backendRef returned invalid YAML" $_i) }}
    {{- end }}
    {{- $backendRefs = mustAppend $backendRefs $_ref }}
  {{- end }}
  {{- $backendRefs = mustUniq $backendRefs }}
  {{- if or (lt (len $backendRefs) 1) (gt (len $backendRefs) 16) }}
    {{- fail "[gateway-api.routing.tlsRouteSpec] rules[0].backendRefs: expected 1 to 16 entries" }}
  {{- end }}
  {{- $_ := set $normalized "backendRefs" $backendRefs }}
  {{- include "base.field" (list "rules" (list $normalized) "base.slice") }}
{{- end }}
