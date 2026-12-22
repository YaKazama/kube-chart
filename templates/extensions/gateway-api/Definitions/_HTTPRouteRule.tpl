{{- /*
  渲染 gateway.networking.k8s.io/v1 的 HTTPRouteRule 字段片段。

  行为 (按 API 字段顺序):
    - name (SectionName，可选): 去除首尾空白并转小写，1～253 字符 SectionName。
    - matches (HTTPRouteMatch array，可选): 只接受原生对象数组，拒绝空白字符串、空对象与 null，去重后最多 64 项；每项委托 gateway-api.definitions.httpRouteMatch。
    - filters (HTTPRouteFilter array，可选): 接受对象或字符串简写数组，元素可混写；拒绝空白字符串、空对象与 null，去重后最多 16 项；字符串委托 gateway-api.definitions.httpRouteFilter.normalize，统一委托 gateway-api.definitions.httpRouteFilter。
    - backendRefs (HTTPBackendRef array，可选): 接受对象或字符串简写数组，元素可混写；拒绝空白字符串、空对象与 null，去重后最多 16 项；字符串委托 gateway-api.definitions.httpBackendRef.normalize，统一委托 gateway-api.definitions.httpBackendRef。
    - timeouts (HTTPRouteTimeouts，可选): 接受对象或 `[request] [backendRequest]` 字符串简写；缺失、null 或空白字符串省略。
    - retry (HTTPRouteRetry，可选): 接受对象或 `[attempts] [backoff] codes (codes, ...)` 字符串简写；缺失、null 或空白字符串省略。
    - sessionPersistence (SessionPersistence，可选): 接受对象或字符串简写；缺失、null、空白字符串或归一化后无字段时省略。

  边界: 字段类型、元素类型、数量、name 格式、简写格式或子模板输出非法，或数组元素为空白字符串/空对象/null 时中断。
  入参: HTTPRouteRule 对象 map，可包含 name、matches、filters、backendRefs、timeouts、retry 与 sessionPersistence。
  返回值: 不含父键的 HTTPRouteRule YAML 字段片段；全部字段为空时返回空内容。

  示例:
    {{- include "gateway-api.definitions.httpRouteRule" (dict "name" "web" "matches" (list (dict "path" "PathPrefix /api")) "backendRefs" (list "svc:80")) }}
*/ -}}
{{- define "gateway-api.definitions.httpRouteRule" -}}
  {{- $const := include "base.env" "" | fromYaml }}

  {{- /* name（SectionName，可选）: 规则名转小写并校验 DNS 子域名格式，空值省略。 */ -}}
  {{- $name := include "base.string.normalize" (include "base.get" (list . "name")) | trim | lower }}
  {{- if $name }}
    {{- if or (gt (len (splitList "" $name)) 253) (not (mustRegexMatch $const.GATEWAY.SECTION_NAME $name)) }}
      {{- fail "[gateway-api.definitions.httpRouteRule] name: expected a DNS subdomain of 1 to 253 characters, e.g. web or web.example.com" }}
    {{- end }}
    {{- include "base.field" (list "name" (quote $name) "base.rawString") }}
  {{- end }}

  {{- /* matches（HTTPRouteMatch array，可选）: 仅接受对象数组，拒绝空白字符串、空对象与 null，去重后最多 64 项。 */ -}}
  {{- $_matchesParsed := include "base.get" (list . "matches") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_matchesParsed) "true" }}
    {{- fail (printf "[gateway-api.definitions.httpRouteRule] matches: %s" (mustFirst $_matchesParsed)) }}
  {{- end }}
  {{- $matches := list }}
  {{- range $_i, $_item := $_matchesParsed }}
    {{- if kindIs "string" $_item }}
      {{- fail (printf "[gateway-api.definitions.httpRouteRule] matches[%d]: expected object type, got 'string'" $_i) }}
    {{- else if kindIs "map" $_item }}
      {{- if not $_item }}
        {{- fail (printf "[gateway-api.definitions.httpRouteRule] matches[%d]: object must not be empty" $_i) }}
      {{- end }}
    {{- else if kindIs "invalid" $_item }}
      {{- fail (printf "[gateway-api.definitions.httpRouteRule] matches[%d]: expected object type, got 'null'" $_i) }}
    {{- else }}
      {{- fail (printf "[gateway-api.definitions.httpRouteRule] matches[%d]: expected object type, got '%s'" $_i (kindOf $_item)) }}
    {{- end }}
    {{- $_rendered := include "gateway-api.definitions.httpRouteMatch" $_item | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail (printf "[gateway-api.definitions.httpRouteRule] matches[%d]: gateway-api.definitions.httpRouteMatch returned invalid YAML" $_i) }}
    {{- end }}
    {{- if $_rendered }}
      {{- $matches = mustAppend $matches $_rendered }}
    {{- end }}
  {{- end }}
  {{- $matches = mustUniq $matches }}
  {{- if gt (len $matches) 64 }}
    {{- fail "[gateway-api.definitions.httpRouteRule] matches: expected at most 64 entries" }}
  {{- end }}
  {{- if $matches }}
    {{- include "base.field" (list "matches" $matches "base.slice") }}
  {{- end }}

  {{- /* filters（HTTPRouteFilter array，可选）: 接受对象或字符串简写，拒绝空白字符串、空对象与 null，去重后最多 16 项。 */ -}}
  {{- $_filtersParsed := include "base.get" (list . "filters") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_filtersParsed) "true" }}
    {{- fail (printf "[gateway-api.definitions.httpRouteRule] filters: %s" (mustFirst $_filtersParsed)) }}
  {{- end }}
  {{- $filters := list }}
  {{- range $_i, $_item := $_filtersParsed }}
    {{- if kindIs "string" $_item }}
      {{- if not (trim $_item) }}
        {{- fail (printf "[gateway-api.definitions.httpRouteRule] filters[%d]: must not be empty" $_i) }}
      {{- end }}
      {{- $_item = include "gateway-api.definitions.httpRouteFilter.normalize" (dict "key" (printf "filters[%d]" $_i) "value" (trim $_item)) | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_item) "true" }}
        {{- fail (printf "[gateway-api.definitions.httpRouteRule] filters[%d]: gateway-api.definitions.httpRouteFilter.normalize returned invalid YAML" $_i) }}
      {{- end }}

    {{- else if kindIs "map" $_item }}
      {{- if not $_item }}
        {{- fail (printf "[gateway-api.definitions.httpRouteRule] filters[%d]: object must not be empty" $_i) }}
      {{- end }}

    {{- else if kindIs "invalid" $_item }}
      {{- fail (printf "[gateway-api.definitions.httpRouteRule] filters[%d]: must not be null" $_i) }}

    {{- else }}
      {{- fail (printf "[gateway-api.definitions.httpRouteRule] filters[%d]: expected object or string type, got '%s'" $_i (kindOf $_item)) }}
    {{- end }}

    {{- $_rendered := include "gateway-api.definitions.httpRouteFilter" $_item | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail (printf "[gateway-api.definitions.httpRouteRule] filters[%d]: gateway-api.definitions.httpRouteFilter returned invalid YAML" $_i) }}
    {{- end }}
    {{- if $_rendered }}
      {{- $filters = mustAppend $filters $_rendered }}
    {{- end }}
  {{- end }}
  {{- $filters = mustUniq $filters }}
  {{- if gt (len $filters) 16 }}
    {{- fail "[gateway-api.definitions.httpRouteRule] filters: expected at most 16 entries" }}
  {{- end }}
  {{- if $filters }}
    {{- include "base.field" (list "filters" $filters "base.slice") }}
  {{- end }}

  {{- /* backendRefs（HTTPBackendRef array，可选）: 接受对象或字符串简写，拒绝空白字符串、空对象与 null，去重后最多 16 项。 */ -}}
  {{- $_backendsParsed := include "base.get" (list . "backendRefs") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_backendsParsed) "true" }}
    {{- fail (printf "[gateway-api.definitions.httpRouteRule] backendRefs: %s" (mustFirst $_backendsParsed)) }}
  {{- end }}
  {{- $backendRefs := list }}
  {{- range $_i, $_item := $_backendsParsed }}
    {{- if kindIs "string" $_item }}
      {{- if not (trim $_item) }}
        {{- fail (printf "[gateway-api.definitions.httpRouteRule] backendRefs[%d]: must not be empty" $_i) }}
      {{- end }}
      {{- $_item = include "gateway-api.definitions.httpBackendRef.normalize" (dict "key" (printf "backendRefs[%d]" $_i) "value" (trim $_item)) | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_item) "true" }}
        {{- fail (printf "[gateway-api.definitions.httpRouteRule] backendRefs[%d]: gateway-api.definitions.httpBackendRef.normalize returned invalid YAML" $_i) }}
      {{- end }}

    {{- else if kindIs "map" $_item }}
      {{- if not $_item }}
        {{- fail (printf "[gateway-api.definitions.httpRouteRule] backendRefs[%d]: object must not be empty" $_i) }}
      {{- end }}

    {{- else if kindIs "invalid" $_item }}
      {{- fail (printf "[gateway-api.definitions.httpRouteRule] backendRefs[%d]: must not be null" $_i) }}

    {{- else }}
      {{- fail (printf "[gateway-api.definitions.httpRouteRule] backendRefs[%d]: expected object or string type, got '%s'" $_i (kindOf $_item)) }}
    {{- end }}

    {{- $_rendered := include "gateway-api.definitions.httpBackendRef" $_item | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail (printf "[gateway-api.definitions.httpRouteRule] backendRefs[%d]: gateway-api.definitions.httpBackendRef returned invalid YAML" $_i) }}
    {{- end }}
    {{- if $_rendered }}
      {{- $backendRefs = mustAppend $backendRefs $_rendered }}
    {{- end }}
  {{- end }}
  {{- $backendRefs = mustUniq $backendRefs }}
  {{- if gt (len $backendRefs) 16 }}
    {{- fail "[gateway-api.definitions.httpRouteRule] backendRefs: expected at most 16 entries" }}
  {{- end }}
  {{- if $backendRefs }}
    {{- include "base.field" (list "backendRefs" $backendRefs "base.slice") }}
  {{- end }}

  {{- /* timeouts（HTTPRouteTimeouts，可选）: 接受对象或 `[request] [backendRequest]` 字符串简写，归一化后委托 gateway-api.definitions.httpRouteTimeouts 渲染。 */ -}}
  {{- $_timeoutsRaw := include "base.get" (list . "timeouts") }}
  {{- if ne (trim $_timeoutsRaw) "" }}
    {{- $_timeoutsParsed := $_timeoutsRaw | fromYaml }}
    {{- $timeoutsInput := dict }}
    {{- $timeoutsProvided := true }}
    {{- if and (ne (include "base.isFromYamlError" $_timeoutsParsed) "true") (kindIs "map" $_timeoutsParsed) }}
      {{- $timeoutsInput = $_timeoutsParsed }}
    {{- else }}
      {{- $_timeoutsText := include "base.string.normalize" (trim $_timeoutsRaw) | trim }}
      {{- if $_timeoutsText }}
        {{- $timeoutsInput = include "gateway-api.definitions.httpRouteTimeouts.normalize" (dict "key" "timeouts" "value" $_timeoutsText) | fromYaml }}
        {{- if eq (include "base.isFromYamlError" $timeoutsInput) "true" }}
          {{- fail "[gateway-api.definitions.httpRouteRule] timeouts: gateway-api.definitions.httpRouteTimeouts.normalize returned invalid YAML" }}
        {{- end }}
      {{- else }}
        {{- $timeoutsProvided = false }}
      {{- end }}
    {{- end }}
    {{- if $timeoutsProvided }}
      {{- $_timeoutsRenderedRaw := include "gateway-api.definitions.httpRouteTimeouts" $timeoutsInput }}
      {{- if ne (trim $_timeoutsRenderedRaw) "" }}
        {{- $_timeoutsRendered := $_timeoutsRenderedRaw | fromYaml }}
        {{- if eq (include "base.isFromYamlError" $_timeoutsRendered) "true" }}
          {{- fail "[gateway-api.definitions.httpRouteRule] timeouts: gateway-api.definitions.httpRouteTimeouts returned invalid YAML" }}
        {{- end }}
        {{- if $_timeoutsRendered }}
          {{- include "base.field" (list "timeouts" $_timeoutsRendered "base.map") }}
        {{- end }}
      {{- end }}
    {{- end }}
  {{- end }}

  {{- /* retry（HTTPRouteRetry，可选）: 接受对象或 `[attempts] [backoff] codes (codes, ...)` 字符串简写，归一化后委托 gateway-api.definitions.httpRouteRetry 渲染。 */ -}}
  {{- $_retryRaw := include "base.get" (list . "retry") }}
  {{- if ne (trim $_retryRaw) "" }}
    {{- $_retryParsed := $_retryRaw | fromYaml }}
    {{- $retryInput := dict }}
    {{- $retryProvided := true }}
    {{- if and (ne (include "base.isFromYamlError" $_retryParsed) "true") (kindIs "map" $_retryParsed) }}
      {{- $retryInput = $_retryParsed }}
    {{- else }}
      {{- $_retryText := include "base.string.normalize" (trim $_retryRaw) | trim }}
      {{- if $_retryText }}
        {{- $retryInput = include "gateway-api.definitions.httpRouteRetry.normalize" (dict "key" "retry" "value" $_retryText) | fromYaml }}
        {{- if eq (include "base.isFromYamlError" $retryInput) "true" }}
          {{- fail "[gateway-api.definitions.httpRouteRule] retry: gateway-api.definitions.httpRouteRetry.normalize returned invalid YAML" }}
        {{- end }}
      {{- else }}
        {{- $retryProvided = false }}
      {{- end }}
    {{- end }}
    {{- if $retryProvided }}
      {{- $_retryRenderedRaw := include "gateway-api.definitions.httpRouteRetry" $retryInput }}
      {{- if ne (trim $_retryRenderedRaw) "" }}
        {{- $_retryRendered := $_retryRenderedRaw | fromYaml }}
        {{- if eq (include "base.isFromYamlError" $_retryRendered) "true" }}
          {{- fail "[gateway-api.definitions.httpRouteRule] retry: gateway-api.definitions.httpRouteRetry returned invalid YAML" }}
        {{- end }}
        {{- if $_retryRendered }}
          {{- include "base.field" (list "retry" $_retryRendered "base.map") }}
        {{- end }}
      {{- end }}
    {{- end }}
  {{- end }}

  {{- /* sessionPersistence（SessionPersistence，可选）: 接受对象或字符串简写，归一化后委托 gateway-api.definitions.sessionPersistence 渲染。 */ -}}
  {{- $_sessionPersistenceRaw := include "base.get" (list . "sessionPersistence") }}
  {{- if ne (trim $_sessionPersistenceRaw) "" }}
    {{- $_sessionPersistenceParsed := $_sessionPersistenceRaw | fromYaml }}
    {{- $sessionPersistenceInput := dict }}
    {{- $sessionPersistenceProvided := true }}
    {{- if and (ne (include "base.isFromYamlError" $_sessionPersistenceParsed) "true") (kindIs "map" $_sessionPersistenceParsed) }}
      {{- $sessionPersistenceInput = $_sessionPersistenceParsed }}
    {{- else }}
      {{- $_sessionPersistenceText := include "base.string.normalize" (trim $_sessionPersistenceRaw) | trim }}
      {{- if $_sessionPersistenceText }}
        {{- $sessionPersistenceInput = include "gateway-api.definitions.sessionPersistence.normalize" (dict "key" "sessionPersistence" "value" $_sessionPersistenceText) | fromYaml }}
        {{- if eq (include "base.isFromYamlError" $sessionPersistenceInput) "true" }}
          {{- fail "[gateway-api.definitions.httpRouteRule] sessionPersistence: gateway-api.definitions.sessionPersistence.normalize returned invalid YAML" }}
        {{- end }}
      {{- else }}
        {{- $sessionPersistenceProvided = false }}
      {{- end }}
    {{- end }}
    {{- if $sessionPersistenceProvided }}
      {{- $_sessionPersistenceRenderedRaw := include "gateway-api.definitions.sessionPersistence" $sessionPersistenceInput }}
      {{- if ne (trim $_sessionPersistenceRenderedRaw) "" }}
        {{- $_sessionPersistenceRendered := $_sessionPersistenceRenderedRaw | fromYaml }}
        {{- if eq (include "base.isFromYamlError" $_sessionPersistenceRendered) "true" }}
          {{- fail "[gateway-api.definitions.httpRouteRule] sessionPersistence: gateway-api.definitions.sessionPersistence returned invalid YAML" }}
        {{- end }}
        {{- if $_sessionPersistenceRendered }}
          {{- include "base.field" (list "sessionPersistence" $_sessionPersistenceRendered "base.map") }}
        {{- end }}
      {{- end }}
    {{- end }}
  {{- end }}
{{- end }}
