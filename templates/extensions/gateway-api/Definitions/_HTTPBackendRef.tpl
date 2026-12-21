{{- /*
  渲染 gateway.networking.k8s.io/v1 的 HTTPBackendRef 字段片段。

  行为 (按 API 字段顺序):
    - group (Group，可选): 委托 gateway-api.definitions.backendRef 校验并渲染。
    - kind (Kind，可选): 同上。
    - name (ObjectName，必填): 同上。
    - namespace (Namespace，可选): 同上。
    - port (PortNumber，条件必填): 同上，核心组 Service 必须指定 1～65535。
    - weight (integer，可选): 同上，范围 0～1000000，显式 0 保留。
    - filters (HTTPRouteFilter array，可选): 接受对象或字符串简写数组，元素可混写；拒绝空白字符串、空对象与 null；去重后最多 16 项，空结果省略。

  边界: 只接收已归一化的 HTTPBackendRef 对象 map；基础引用委托 gateway-api.definitions.backendRef，filters 元素为空白字符串/空对象/null、非法或超限时中断。
  入参: HTTPBackendRef 对象 map，包含 BackendRef 字段与可选 filters。
  返回值: 不含列表标记的 HTTPBackendRef YAML 字段片段。

  示例:
    {{- include "gateway-api.definitions.httpBackendRef" (dict "name" "svc" "port" 443 "weight" 0) }}
*/ -}}
{{- define "gateway-api.definitions.httpBackendRef" -}}
  {{- /* group、kind、name、namespace、port、weight: 复用 gateway-api.definitions.backendRef 的字段校验与渲染。 */ -}}
  {{- include "gateway-api.definitions.backendRef" . }}

  {{- /* filters（HTTPRouteFilter array，可选）: 对象或字符串简写拒绝空白字符串、空对象与 null，去重后最多 16 项；空结果省略。 */ -}}
  {{- $_filtersParsed := include "base.get" (list . "filters") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_filtersParsed) "true" }}
    {{- fail (printf "[gateway-api.definitions.httpBackendRef] filters: %s" (mustFirst $_filtersParsed)) }}
  {{- end }}
  {{- $filters := list }}
  {{- range $_i, $_item := $_filtersParsed }}
    {{- if kindIs "string" $_item }}
      {{- if not (trim $_item) }}
        {{- fail (printf "[gateway-api.definitions.httpBackendRef] filters[%d]: must not be empty" $_i) }}
      {{- end }}
      {{- $_item = include "gateway-api.definitions.httpRouteFilter.normalize" (dict "key" (printf "filters[%d]" $_i) "value" (trim $_item)) | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_item) "true" }}
        {{- fail (printf "[gateway-api.definitions.httpBackendRef] filters[%d]: gateway-api.definitions.httpRouteFilter.normalize returned invalid YAML" $_i) }}
      {{- end }}

    {{- else if kindIs "map" $_item }}
      {{- if not $_item }}
        {{- fail (printf "[gateway-api.definitions.httpBackendRef] filters[%d]: object must not be empty" $_i) }}
      {{- end }}

    {{- else if kindIs "invalid" $_item }}
      {{- fail (printf "[gateway-api.definitions.httpBackendRef] filters[%d]: must not be null" $_i) }}

    {{- else }}
      {{- fail (printf "[gateway-api.definitions.httpBackendRef] filters[%d]: expected object or string type, got '%s'" $_i (kindOf $_item)) }}
    {{- end }}

    {{- $_rendered := include "gateway-api.definitions.httpRouteFilter" $_item | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail (printf "[gateway-api.definitions.httpBackendRef] filters[%d]: gateway-api.definitions.httpRouteFilter returned invalid YAML" $_i) }}
    {{- end }}
    {{- if $_rendered }}
      {{- $filters = mustAppend $filters $_rendered }}
    {{- end }}
  {{- end }}
  {{- $filters = mustUniq $filters }}
  {{- if gt (len $filters) 16 }}
    {{- fail "[gateway-api.definitions.httpBackendRef] filters: expected at most 16 entries" }}
  {{- end }}
  {{- if $filters }}
    {{- include "base.field" (list "filters" $filters "base.slice") }}
  {{- end }}
{{- end }}


{{- /*
  把 HTTPBackendRef 字符串简写归一化为对象 map。

  行为:
    - 使用 GATEWAY.GRPC_ROUTE.BACKEND_REF_FILTERS 识别可选 filters (...) 后缀，并拆分基础引用与过滤器列表原文。
    - 基础引用委托 gateway-api.definitions.backendRef.normalize。
    - filters 括号内按逗号拆分，含空段或空括号时中断，每组委托 gateway-api.definitions.httpRouteFilter.normalize；最多 4 组。
    - 不校验基础引用字段与过滤器内部字段，由 gateway-api.definitions.httpBackendRef 负责。

  边界: 只解析已解码的字符串简写；后缀、基础引用、过滤器、空段、空括号或组数非法时中断。

  入参: dict，包含字段路径 key 与字符串简写 value。
  返回值: HTTPBackendRef 对象 map 的 YAML 字符串。

  示例:
    {{- include "gateway-api.definitions.httpBackendRef.normalize" (dict "key" "backendRefs[0]" "value" "svc:443#9 filters (ResponseHeaderModifier -> add (x-backend=canary))") }}
*/ -}}
{{- define "gateway-api.definitions.httpBackendRef.normalize" -}}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $key := .key }}
  {{- $value := trim .value }}
  {{- $pattern := $const.GATEWAY.GRPC_ROUTE.BACKEND_REF_FILTERS }}
  {{- $baseValue := $value }}
  {{- $filters := list }}
  {{- if mustRegexMatch $pattern $value }}
    {{- $baseValue = mustRegexReplaceAll $pattern $value "$1" | trim }}
    {{- $_content := mustRegexReplaceAll $pattern $value "$2" | trim }}
    {{- if not $_content }}
      {{- fail (printf "[gateway-api.definitions.httpBackendRef] %s: filters (...) must contain at least one filter" $key) }}
    {{- end }}
    {{- $_groups := mustRegexSplit $const.SPLIT.COMMA $_content -1 }}
    {{- range $_i, $_group := $_groups }}
      {{- $_entry := trim $_group }}
      {{- if not $_entry }}
        {{- fail (printf "[gateway-api.definitions.httpBackendRef] %s.filters[%d]: must not be empty" $key $_i) }}
      {{- end }}
      {{- $_normalized := include "gateway-api.definitions.httpRouteFilter.normalize" (dict "key" (printf "%s.filters[%d]" $key $_i) "value" $_entry) | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_normalized) "true" }}
        {{- fail (printf "[gateway-api.definitions.httpBackendRef] %s: gateway-api.definitions.httpRouteFilter.normalize returned invalid YAML" $key) }}
      {{- end }}
      {{- $filters = mustAppend $filters $_normalized }}
    {{- end }}
    {{- if not $filters }}
      {{- fail (printf "[gateway-api.definitions.httpBackendRef] %s: filters (...) must contain at least one filter" $key) }}
    {{- end }}
    {{- if gt (len $filters) 4 }}
      {{- fail (printf "[gateway-api.definitions.httpBackendRef] %s: filters (...) allows at most 4 entries" $key) }}
    {{- end }}
  {{- end }}
  {{- $_backendRef := include "gateway-api.definitions.backendRef.normalize" (dict "key" $key "value" $baseValue) | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_backendRef) "true" }}
    {{- fail (printf "[gateway-api.definitions.httpBackendRef] %s: gateway-api.definitions.backendRef.normalize returned invalid YAML" $key) }}
  {{- end }}
  {{- if $filters }}
    {{- $_ := set $_backendRef "filters" $filters }}
  {{- end }}
  {{- toYaml $_backendRef }}
{{- end }}
