{{- /*
  渲染 gateway.networking.k8s.io/v1 的 GRPCRouteSpec 字段片段。

  行为 (按 API 字段顺序):
    - parentRefs (ParentReference array，可选): 接受 ParentReference 对象或字符串简写数组，元素可混写，委托 gateway-api.definitions.parentReference；校验同一父资源的选择字段组合一致且选择值不重复；拒绝空白字符串、空对象与 null，去重后最多 32 项，空结果省略。
    - useDefaultGateways (GatewayDefaultScope，可选): 只接受 All 与 None，输入不区分大小写并归一化为官方值；缺失或 null 时省略，空字符串、仅空白字符串、非法值或无效类型中断。
    - hostnames (Hostname array，可选): 只接受字符串数组，拒绝空白字符串、空对象与 null；元素去除首尾空白并转小写；1～253 字符 Hostname，拒绝 IP 地址；去重后最多 16 项，空结果省略。
    - rules (GRPCRouteRule array，可选): 只接受对象数组，拒绝空白字符串、空对象与 null，每项委托 gateway-api.definitions.grpcRouteRule；规则名称在同一 GRPCRoute 内须唯一；去重后最多 16 项，空结果省略。

  边界: 非数组、非法元素类型、数组元素为空白字符串/空对象/null、数量、枚举、引用选择冲突或字段格式非法时中断。
  入参: 上下文 map，GRPCRouteSpec 字段直接位于 `.`，与 ObjectMeta 字段同层；可包含 parentRefs、useDefaultGateways、hostnames 与 rules。
  返回值: GRPCRouteSpec YAML 字段片段；全部字段未产生输出时返回空内容。

  示例:
    {{- include "gateway-api.routing.grpcRouteSpec" (dict "parentRefs" (list "edge") "rules" (list (dict "backendRefs" (list "backend:443")))) }}
*/ -}}
{{- define "gateway-api.routing.grpcRouteSpec" -}}
  {{- $const := include "base.env" "" | fromYaml }}

  {{- /* parentRefs（ParentReference array，可选）: 接受对象或字符串简写，拒绝空白字符串、空对象与 null，去重后最多 32 项；同一父资源选择字段不一致时中断。 */ -}}
  {{- $_parents := include "base.get" (list . "parentRefs") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_parents) "true" }}
    {{- fail (printf "[gateway-api.routing.grpcRouteSpec] parentRefs: %s" (mustFirst $_parents)) }}
  {{- end }}
  {{- $parentRefs := list }}
  {{- if $_parents }}
    {{- $namespace := include "base.namespace" . }}
    {{- $seen := dict }}
    {{- range $_i, $_parent := $_parents }}
      {{- if kindIs "string" $_parent }}
        {{- if not (trim $_parent) }}
          {{- fail (printf "[gateway-api.routing.grpcRouteSpec] parentRefs[%d]: must not be empty" $_i) }}
        {{- end }}
        {{- $_parent = include "gateway-api.definitions.parentReference.normalize" (dict "key" (printf "parentRefs[%d]" $_i) "value" $_parent) | fromYaml }}
        {{- if eq (include "base.isFromYamlError" $_parent) "true" }}
          {{- fail (printf "[gateway-api.routing.grpcRouteSpec] parentRefs[%d]: gateway-api.definitions.parentReference.normalize returned invalid YAML" $_i) }}
        {{- end }}

      {{- else if kindIs "map" $_parent }}
        {{- if not $_parent }}
          {{- fail (printf "[gateway-api.routing.grpcRouteSpec] parentRefs[%d]: object must not be empty" $_i) }}
        {{- end }}

      {{- else if kindIs "invalid" $_parent }}
        {{- fail (printf "[gateway-api.routing.grpcRouteSpec] parentRefs[%d]: must not be null" $_i) }}

      {{- else }}
        {{- fail (printf "[gateway-api.routing.grpcRouteSpec] parentRefs[%d]: expected object or string type, got '%s'" $_i (kindOf $_parent)) }}
      {{- end }}

      {{- $_ref := include "gateway-api.definitions.parentReference" $_parent | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_ref) "true" }}
        {{- fail (printf "[gateway-api.routing.grpcRouteSpec] parentRefs[%d]: gateway-api.definitions.parentReference returned invalid YAML" $_i) }}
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
        {{- fail (printf "[gateway-api.routing.grpcRouteSpec] parentRefs[%d]: inconsistent use of sectionName and port for the same parent" $_i) }}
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
    {{- fail "[gateway-api.routing.grpcRouteSpec] parentRefs: expected at most 32 entries" }}
  {{- end }}
  {{- if $parentRefs }}
    {{- include "base.field" (list "parentRefs" $parentRefs "base.slice") }}
  {{- end }}

  {{- /* useDefaultGateways（GatewayDefaultScope，可选）: 只接受 All 与 None，输入不区分大小写并归一化。 */ -}}
  {{- $_scopeRaw := include "base.get" (list . "useDefaultGateways" (dict "allowEmpty" false)) }}
  {{- if $_scopeRaw }}
    {{- $allowed := list "All" "None" }}
    {{- $scope := include "base.string.enum" (list (include "base.string.normalize" $_scopeRaw | trim) $allowed) }}
    {{- include "base.field" (list "useDefaultGateways" $scope "base.string" $allowed) }}
  {{- end }}

  {{- /* hostnames（Hostname array，可选）: 字符串数组拒绝空白字符串、空对象与 null，去重后最多 16 项，转为小写并校验 Hostname，拒绝 IP。 */ -}}
  {{- $_hostnames := include "base.get" (list . "hostnames") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_hostnames) "true" }}
    {{- fail (printf "[gateway-api.routing.grpcRouteSpec] hostnames: %s" (mustFirst $_hostnames)) }}
  {{- end }}
  {{- $hostnames := list }}
  {{- range $_i, $_hostname := $_hostnames }}
    {{- if not (kindIs "string" $_hostname) }}
      {{- fail (printf "[gateway-api.routing.grpcRouteSpec] hostnames[%d]: expected string" $_i) }}
    {{- end }}
    {{- $hostname := lower (trim $_hostname) }}
    {{- if not $hostname }}
      {{- fail (printf "[gateway-api.routing.grpcRouteSpec] hostnames[%d]: must not be empty" $_i) }}
    {{- end }}
    {{- if or (gt (len $hostname) 253) (not (mustRegexMatch $const.GATEWAY.HOSTNAME $hostname)) }}
      {{- fail (printf "[gateway-api.routing.grpcRouteSpec] hostnames[%d]: expected a hostname up to 253 characters, e.g. example.com or *.example.com" $_i) }}
    {{- end }}
    {{- if mustRegexMatch $const.NET.IPV4 $hostname }}
      {{- fail (printf "[gateway-api.routing.grpcRouteSpec] hostnames[%d]: IP addresses are not allowed" $_i) }}
    {{- end }}
    {{- $hostnames = mustAppend $hostnames $hostname }}
  {{- end }}
  {{- $hostnames = mustUniq $hostnames }}
  {{- if gt (len $hostnames) 16 }}
    {{- fail "[gateway-api.routing.grpcRouteSpec] hostnames: expected at most 16 entries" }}
  {{- end }}
  {{- if $hostnames }}
    {{- include "base.field" (list "hostnames" $hostnames "base.slice") }}
  {{- end }}

  {{- /* rules（GRPCRouteRule array，可选）: 仅接受对象数组，拒绝空白字符串、空对象与 null，去重后最多 16 项；规则名称在同一资源内唯一。 */ -}}
  {{- $_rulesParsed := include "base.get" (list . "rules") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_rulesParsed) "true" }}
    {{- fail (printf "[gateway-api.routing.grpcRouteSpec] rules: %s" (mustFirst $_rulesParsed)) }}
  {{- end }}
  {{- $rules := list }}
  {{- $seenNames := dict }}
  {{- range $_i, $_rule := $_rulesParsed }}
    {{- if kindIs "string" $_rule }}
      {{- fail (printf "[gateway-api.routing.grpcRouteSpec] rules[%d]: expected object type, got 'string'" $_i) }}
    {{- else if kindIs "map" $_rule }}
      {{- if not $_rule }}
        {{- fail (printf "[gateway-api.routing.grpcRouteSpec] rules[%d]: object must not be empty" $_i) }}
      {{- end }}
    {{- else if kindIs "invalid" $_rule }}
      {{- fail (printf "[gateway-api.routing.grpcRouteSpec] rules[%d]: expected object type, got 'null'" $_i) }}
    {{- else }}
      {{- fail (printf "[gateway-api.routing.grpcRouteSpec] rules[%d]: expected object type, got '%s'" $_i (kindOf $_rule)) }}
    {{- end }}
    {{- $_rendered := include "gateway-api.definitions.grpcRouteRule" $_rule | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail (printf "[gateway-api.routing.grpcRouteSpec] rules[%d]: gateway-api.definitions.grpcRouteRule returned invalid YAML" $_i) }}
    {{- end }}
    {{- if $_rendered }}
      {{- if hasKey $_rendered "name" }}
        {{- $_ruleName := lower (get $_rendered "name") }}
        {{- if hasKey $seenNames $_ruleName }}
          {{- fail (printf "[gateway-api.routing.grpcRouteSpec] rules[%d].name: duplicate rule name '%s'" $_i $_ruleName) }}
        {{- end }}
        {{- $_ := set $seenNames $_ruleName true }}
      {{- end }}
      {{- $rules = mustAppend $rules $_rendered }}
    {{- end }}
  {{- end }}
  {{- $rules = mustUniq $rules }}
  {{- if gt (len $rules) 16 }}
    {{- fail "[gateway-api.routing.grpcRouteSpec] rules: expected at most 16 entries" }}
  {{- end }}
  {{- if $rules }}
    {{- include "base.field" (list "rules" $rules "base.slice") }}
  {{- end }}
{{- end }}
