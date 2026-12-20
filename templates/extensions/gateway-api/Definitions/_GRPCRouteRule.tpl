{{- /*
  渲染 gateway.networking.k8s.io/v1 的 GRPCRouteRule 字段片段。

  行为 (按 API 字段顺序):
    - name (SectionName，可选): 1～253 字符的 DNS 子域名，转小写输出。
    - matches (GRPCRouteMatch array，可选): 只接受原生对象数组，拒绝空白字符串、空对象与 null，去重后最多 64 项；每项委托 gateway-api.definitions.grpcRouteMatch。
    - filters (GRPCRouteFilter array，可选): 接受对象或字符串简写数组，元素可混写；拒绝空白字符串、空对象与 null，去重后最多 16 项；字符串委托 gateway-api.definitions.grpcRouteFilter.normalize，统一委托 gateway-api.definitions.grpcRouteFilter。
    - backendRefs (GRPCBackendRef array，可选): 接受对象或字符串简写数组，元素可混写；拒绝空白字符串、空对象与 null，去重后最多 16 项；字符串委托 gateway-api.definitions.grpcBackendRef.normalize，统一委托 gateway-api.definitions.grpcBackendRef。
    - sessionPersistence (SessionPersistence，可选): 接受对象或字符串简写；缺失、null、空白字符串或归一化后无字段时省略；字符串委托 gateway-api.definitions.sessionPersistence.normalize，统一委托 gateway-api.definitions.sessionPersistence。

  边界: 字段类型、元素类型、数量、name 格式或子模板输出非法，或数组元素为空白字符串/空对象/null 时中断。
  入参: GRPCRouteRule 对象 map，可包含 name、matches、filters、backendRefs 与 sessionPersistence。
  返回值: 不含父键的 GRPCRouteRule YAML 字段片段；全部字段为空时返回空内容。

  示例:
    {{- include "gateway-api.definitions.grpcRouteRule" (dict "name" "grpc" "filters" (list "RequestHeaderModifier -> set (x-route=grpc)") "backendRefs" (list "backend:443")) }}
*/ -}}
{{- define "gateway-api.definitions.grpcRouteRule" -}}
  {{- $const := include "base.env" "" | fromYaml }}

  {{- /* name（SectionName，可选）: 规则名转小写并校验 DNS 子域名格式，空值省略。 */ -}}
  {{- $name := include "base.string.normalize" (include "base.get" (list . "name")) | trim | lower }}
  {{- if $name }}
    {{- if or (gt (len (splitList "" $name)) 253) (not (mustRegexMatch $const.GATEWAY.SECTION_NAME $name)) }}
      {{- fail "[gateway-api.definitions.grpcRouteRule] name: expected a DNS subdomain of 1 to 253 characters, e.g. grpc or grpc.example.com" }}
    {{- end }}
  {{- end }}

  {{- /* matches（GRPCRouteMatch array，可选）: 仅接受对象数组，拒绝空白字符串、空对象与 null，去重后最多 64 项。 */ -}}
  {{- $_matchesParsed := include "base.get" (list . "matches") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_matchesParsed) "true" }}
    {{- fail (printf "[gateway-api.definitions.grpcRouteRule] matches: %s" (mustFirst $_matchesParsed)) }}
  {{- end }}
  {{- $matches := list }}
  {{- range $_i, $_item := $_matchesParsed }}
    {{- if kindIs "string" $_item }}
      {{- fail (printf "[gateway-api.definitions.grpcRouteRule] matches[%d]: expected object type, got 'string'" $_i) }}
    {{- else if kindIs "map" $_item }}
      {{- if not $_item }}
        {{- fail (printf "[gateway-api.definitions.grpcRouteRule] matches[%d]: object must not be empty" $_i) }}
      {{- end }}
    {{- else if kindIs "invalid" $_item }}
      {{- fail (printf "[gateway-api.definitions.grpcRouteRule] matches[%d]: expected object type, got 'null'" $_i) }}
    {{- else }}
      {{- fail (printf "[gateway-api.definitions.grpcRouteRule] matches[%d]: expected object type, got '%s'" $_i (kindOf $_item)) }}
    {{- end }}
    {{- $_rendered := include "gateway-api.definitions.grpcRouteMatch" $_item | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail (printf "[gateway-api.definitions.grpcRouteRule] matches[%d]: gateway-api.definitions.grpcRouteMatch returned invalid YAML" $_i) }}
    {{- end }}
    {{- if $_rendered }}
      {{- $matches = mustAppend $matches $_rendered }}
    {{- end }}
  {{- end }}
  {{- $matches = mustUniq $matches }}
  {{- if gt (len $matches) 64 }}
    {{- fail "[gateway-api.definitions.grpcRouteRule] matches: expected at most 64 entries" }}
  {{- end }}

  {{- /* filters（GRPCRouteFilter array，可选）: 接受对象或字符串简写，拒绝空白字符串、空对象与 null，去重后最多 16 项。 */ -}}
  {{- $_filtersParsed := include "base.get" (list . "filters") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_filtersParsed) "true" }}
    {{- fail (printf "[gateway-api.definitions.grpcRouteRule] filters: %s" (mustFirst $_filtersParsed)) }}
  {{- end }}
  {{- $filters := list }}
  {{- range $_i, $_item := $_filtersParsed }}
    {{- if kindIs "string" $_item }}
      {{- if not (trim $_item) }}
        {{- fail (printf "[gateway-api.definitions.grpcRouteRule] filters[%d]: must not be empty" $_i) }}
      {{- end }}
      {{- $_item = include "gateway-api.definitions.grpcRouteFilter.normalize" (dict "key" (printf "filters[%d]" $_i) "value" (trim $_item)) | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_item) "true" }}
        {{- fail (printf "[gateway-api.definitions.grpcRouteRule] filters[%d]: gateway-api.definitions.grpcRouteFilter.normalize returned invalid YAML" $_i) }}
      {{- end }}

    {{- else if kindIs "map" $_item }}
      {{- if not $_item }}
        {{- fail (printf "[gateway-api.definitions.grpcRouteRule] filters[%d]: object must not be empty" $_i) }}
      {{- end }}

    {{- else if kindIs "invalid" $_item }}
      {{- fail (printf "[gateway-api.definitions.grpcRouteRule] filters[%d]: must not be null" $_i) }}

    {{- else }}
      {{- fail (printf "[gateway-api.definitions.grpcRouteRule] filters[%d]: expected object or string type, got '%s'" $_i (kindOf $_item)) }}
    {{- end }}

    {{- $_rendered := include "gateway-api.definitions.grpcRouteFilter" $_item | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail (printf "[gateway-api.definitions.grpcRouteRule] filters[%d]: gateway-api.definitions.grpcRouteFilter returned invalid YAML" $_i) }}
    {{- end }}
    {{- if $_rendered }}
      {{- $filters = mustAppend $filters $_rendered }}
    {{- end }}
  {{- end }}
  {{- $filters = mustUniq $filters }}
  {{- if gt (len $filters) 16 }}
    {{- fail "[gateway-api.definitions.grpcRouteRule] filters: expected at most 16 entries" }}
  {{- end }}

  {{- /* backendRefs（GRPCBackendRef array，可选）: 接受对象或字符串简写，拒绝空白字符串、空对象与 null，去重后最多 16 项。 */ -}}
  {{- $_backendsParsed := include "base.get" (list . "backendRefs") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_backendsParsed) "true" }}
    {{- fail (printf "[gateway-api.definitions.grpcRouteRule] backendRefs: %s" (mustFirst $_backendsParsed)) }}
  {{- end }}
  {{- $backendRefs := list }}
  {{- range $_i, $_item := $_backendsParsed }}
    {{- if kindIs "string" $_item }}
      {{- if not (trim $_item) }}
        {{- fail (printf "[gateway-api.definitions.grpcRouteRule] backendRefs[%d]: must not be empty" $_i) }}
      {{- end }}
      {{- $_item = include "gateway-api.definitions.grpcBackendRef.normalize" (dict "key" (printf "backendRefs[%d]" $_i) "value" (trim $_item)) | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_item) "true" }}
        {{- fail (printf "[gateway-api.definitions.grpcRouteRule] backendRefs[%d]: gateway-api.definitions.grpcBackendRef.normalize returned invalid YAML" $_i) }}
      {{- end }}

    {{- else if kindIs "map" $_item }}
      {{- if not $_item }}
        {{- fail (printf "[gateway-api.definitions.grpcRouteRule] backendRefs[%d]: object must not be empty" $_i) }}
      {{- end }}

    {{- else if kindIs "invalid" $_item }}
      {{- fail (printf "[gateway-api.definitions.grpcRouteRule] backendRefs[%d]: must not be null" $_i) }}

    {{- else }}
      {{- fail (printf "[gateway-api.definitions.grpcRouteRule] backendRefs[%d]: expected object or string type, got '%s'" $_i (kindOf $_item)) }}
    {{- end }}

    {{- $_rendered := include "gateway-api.definitions.grpcBackendRef" $_item | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail (printf "[gateway-api.definitions.grpcRouteRule] backendRefs[%d]: gateway-api.definitions.grpcBackendRef returned invalid YAML" $_i) }}
    {{- end }}
    {{- if $_rendered }}
      {{- $backendRefs = mustAppend $backendRefs $_rendered }}
    {{- end }}
  {{- end }}
  {{- $backendRefs = mustUniq $backendRefs }}
  {{- if gt (len $backendRefs) 16 }}
    {{- fail "[gateway-api.definitions.grpcRouteRule] backendRefs: expected at most 16 entries" }}
  {{- end }}

  {{- /* sessionPersistence（SessionPersistence，可选）: 接受对象或字符串简写，归一化后无字段时省略。 */ -}}
  {{- $_spRaw := include "base.get" (list . "sessionPersistence") }}
  {{- $sessionPersistence := dict }}
  {{- if ne (trim $_spRaw) "" }}
    {{- $_spInput := dict }}
    {{- $_spParsed := $_spRaw | fromYaml }}
    {{- if and (ne (include "base.isFromYamlError" $_spParsed) "true") (kindIs "map" $_spParsed) }}
      {{- $_spInput = $_spParsed }}
    {{- else }}
      {{- $_spString := include "base.string.normalize" (trim $_spRaw) | trim }}
      {{- if $_spString }}
        {{- $_spInput = include "gateway-api.definitions.sessionPersistence.normalize" (dict "key" "sessionPersistence" "value" $_spString) | fromYaml }}
        {{- if eq (include "base.isFromYamlError" $_spInput) "true" }}
          {{- fail "[gateway-api.definitions.grpcRouteRule] sessionPersistence: gateway-api.definitions.sessionPersistence.normalize returned invalid YAML" }}
        {{- end }}
      {{- end }}
    {{- end }}
    {{- if $_spInput }}
      {{- $_spRendered := include "gateway-api.definitions.sessionPersistence" $_spInput | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_spRendered) "true" }}
        {{- fail "[gateway-api.definitions.grpcRouteRule] sessionPersistence: gateway-api.definitions.sessionPersistence returned invalid YAML" }}
      {{- end }}
      {{- if $_spRendered }}
        {{- $sessionPersistence = $_spRendered }}
      {{- end }}
    {{- end }}
  {{- end }}

  {{- /* 按 API 字段顺序输出 name → matches → filters → backendRefs → sessionPersistence。 */ -}}
  {{- if $name }}
    {{- include "base.field" (list "name" (quote $name) "base.rawString") }}
  {{- end }}
  {{- if $matches }}
    {{- include "base.field" (list "matches" $matches "base.slice") }}
  {{- end }}
  {{- if $filters }}
    {{- include "base.field" (list "filters" $filters "base.slice") }}
  {{- end }}
  {{- if $backendRefs }}
    {{- include "base.field" (list "backendRefs" $backendRefs "base.slice") }}
  {{- end }}
  {{- if $sessionPersistence }}
    {{- include "base.field" (list "sessionPersistence" $sessionPersistence "base.map") }}
  {{- end }}
{{- end }}
