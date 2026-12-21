{{- /*
  渲染 gateway.networking.k8s.io/v1 的 HTTPRouteMatch 字段片段。

  行为 (按 API 字段顺序):
    - path (HTTPPathMatch，可选): 接受 HTTPPathMatch 对象或 `[type] [value]` 字符串简写；字符串简写由 gateway-api.definitions.httpPathMatch.normalize 归一化；空对象或无字段时省略。
    - headers (HTTPHeaderMatch array，可选): 接受对象或 `[type] <name=value>` 字符串简写数组，元素可混写；字符串简写由 gateway-api.definitions.httpHeaderMatch.normalize 归一化；拒绝空白字符串、空对象与 null；去重后最多 16 项，空结果省略。
    - queryParams (HTTPQueryParamMatch array，可选): 接受对象或 `[type] <name=value>` 字符串简写数组，元素可混写；字符串简写由 gateway-api.definitions.httpQueryParamMatch.normalize 归一化；拒绝空白字符串、空对象与 null；去重后最多 16 项，空结果省略。
    - method (HTTPMethod，可选): 只接受 GET、HEAD、POST、PUT、DELETE、CONNECT、OPTIONS、TRACE、PATCH，输入不区分大小写并归一化为官方大写值；缺失或空白时省略。

  边界: 非数组、元素类型非法、数组元素为空白字符串/空对象/null、方法枚举非法、数量超限或字段格式非法时中断。
  入参: HTTPRouteMatch 对象 map，可包含 path、headers、queryParams 与 method。
  返回值: 不含父键的 HTTPRouteMatch YAML 字段片段；全部字段为空时返回空内容。

  示例:
    {{- include "gateway-api.definitions.httpRouteMatch" (dict "path" "PathPrefix /api" "method" "get" "headers" (list "Exact x-version=2")) }}
*/ -}}
{{- define "gateway-api.definitions.httpRouteMatch" -}}
  {{- /* path（HTTPPathMatch，可选）: 接受对象或字符串简写，归一化后委托 gateway-api.definitions.httpPathMatch 渲染；空对象或无有效字段时省略。 */ -}}
  {{- $_pathRaw := include "base.get" (list . "path") }}
  {{- if ne (trim $_pathRaw) "" }}
    {{- $_pathParsed := $_pathRaw | fromYaml }}
    {{- $pathInput := dict }}
    {{- $pathProvided := true }}
    {{- if and (ne (include "base.isFromYamlError" $_pathParsed) "true") (kindIs "map" $_pathParsed) }}
      {{- $pathInput = $_pathParsed }}
    {{- else }}
      {{- $_pathText := include "base.string.normalize" (trim $_pathRaw) | trim }}
      {{- if $_pathText }}
        {{- $pathInput = include "gateway-api.definitions.httpPathMatch.normalize" (dict "key" "path" "value" $_pathText) | fromYaml }}
        {{- if eq (include "base.isFromYamlError" $pathInput) "true" }}
          {{- fail "[gateway-api.definitions.httpRouteMatch] path: gateway-api.definitions.httpPathMatch.normalize returned invalid YAML" }}
        {{- end }}
      {{- else }}
        {{- $pathProvided = false }}
      {{- end }}
    {{- end }}
    {{- if $pathProvided }}
      {{- $pathOutput := include "gateway-api.definitions.httpPathMatch" $pathInput | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $pathOutput) "true" }}
        {{- fail "[gateway-api.definitions.httpRouteMatch] path: gateway-api.definitions.httpPathMatch returned invalid YAML" }}
      {{- end }}
      {{- if $pathOutput }}
        {{- include "base.field" (list "path" $pathOutput "base.map") }}
      {{- end }}
    {{- end }}
  {{- end }}

  {{- /* headers（HTTPHeaderMatch array，可选）: 对象或字符串简写拒绝空白字符串、空对象与 null，去重后最多 16 项；空结果省略。 */ -}}
  {{- $_headersParsed := include "base.get" (list . "headers") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_headersParsed) "true" }}
    {{- fail (printf "[gateway-api.definitions.httpRouteMatch] headers: %s" (mustFirst $_headersParsed)) }}
  {{- end }}
  {{- $headers := list }}
  {{- range $_i, $_item := $_headersParsed }}
    {{- if kindIs "string" $_item }}
      {{- if not (trim $_item) }}
        {{- fail (printf "[gateway-api.definitions.httpRouteMatch] headers[%d]: must not be empty" $_i) }}
      {{- end }}
      {{- $_item = include "gateway-api.definitions.httpHeaderMatch.normalize" (dict "key" (printf "headers[%d]" $_i) "value" (trim $_item)) | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_item) "true" }}
        {{- fail (printf "[gateway-api.definitions.httpRouteMatch] headers[%d]: gateway-api.definitions.httpHeaderMatch.normalize returned invalid YAML" $_i) }}
      {{- end }}

    {{- else if kindIs "map" $_item }}
      {{- if not $_item }}
        {{- fail (printf "[gateway-api.definitions.httpRouteMatch] headers[%d]: object must not be empty" $_i) }}
      {{- end }}

    {{- else if kindIs "invalid" $_item }}
      {{- fail (printf "[gateway-api.definitions.httpRouteMatch] headers[%d]: must not be null" $_i) }}

    {{- else }}
      {{- fail (printf "[gateway-api.definitions.httpRouteMatch] headers[%d]: expected object or string type, got '%s'" $_i (kindOf $_item)) }}
    {{- end }}

    {{- $_rendered := include "gateway-api.definitions.httpHeaderMatch" $_item | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail (printf "[gateway-api.definitions.httpRouteMatch] headers[%d]: gateway-api.definitions.httpHeaderMatch returned invalid YAML" $_i) }}
    {{- end }}
    {{- if $_rendered }}
      {{- $headers = mustAppend $headers $_rendered }}
    {{- end }}
  {{- end }}
  {{- $headers = mustUniq $headers }}
  {{- if gt (len $headers) 16 }}
    {{- fail "[gateway-api.definitions.httpRouteMatch] headers: expected at most 16 entries" }}
  {{- end }}
  {{- if $headers }}
    {{- include "base.field" (list "headers" $headers "base.slice") }}
  {{- end }}

  {{- /* queryParams（HTTPQueryParamMatch array，可选）: 对象或字符串简写拒绝空白字符串、空对象与 null，去重后最多 16 项；空结果省略。 */ -}}
  {{- $_queryParsed := include "base.get" (list . "queryParams") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_queryParsed) "true" }}
    {{- fail (printf "[gateway-api.definitions.httpRouteMatch] queryParams: %s" (mustFirst $_queryParsed)) }}
  {{- end }}
  {{- $queryParams := list }}
  {{- range $_i, $_item := $_queryParsed }}
    {{- if kindIs "string" $_item }}
      {{- if not (trim $_item) }}
        {{- fail (printf "[gateway-api.definitions.httpRouteMatch] queryParams[%d]: must not be empty" $_i) }}
      {{- end }}
      {{- $_item = include "gateway-api.definitions.httpQueryParamMatch.normalize" (dict "key" (printf "queryParams[%d]" $_i) "value" (trim $_item)) | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_item) "true" }}
        {{- fail (printf "[gateway-api.definitions.httpRouteMatch] queryParams[%d]: gateway-api.definitions.httpQueryParamMatch.normalize returned invalid YAML" $_i) }}
      {{- end }}

    {{- else if kindIs "map" $_item }}
      {{- if not $_item }}
        {{- fail (printf "[gateway-api.definitions.httpRouteMatch] queryParams[%d]: object must not be empty" $_i) }}
      {{- end }}

    {{- else if kindIs "invalid" $_item }}
      {{- fail (printf "[gateway-api.definitions.httpRouteMatch] queryParams[%d]: must not be null" $_i) }}

    {{- else }}
      {{- fail (printf "[gateway-api.definitions.httpRouteMatch] queryParams[%d]: expected object or string type, got '%s'" $_i (kindOf $_item)) }}
    {{- end }}

    {{- $_rendered := include "gateway-api.definitions.httpQueryParamMatch" $_item | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail (printf "[gateway-api.definitions.httpRouteMatch] queryParams[%d]: gateway-api.definitions.httpQueryParamMatch returned invalid YAML" $_i) }}
    {{- end }}
    {{- if $_rendered }}
      {{- $queryParams = mustAppend $queryParams $_rendered }}
    {{- end }}
  {{- end }}
  {{- $queryParams = mustUniq $queryParams }}
  {{- if gt (len $queryParams) 16 }}
    {{- fail "[gateway-api.definitions.httpRouteMatch] queryParams: expected at most 16 entries" }}
  {{- end }}
  {{- if $queryParams }}
    {{- include "base.field" (list "queryParams" $queryParams "base.slice") }}
  {{- end }}

  {{- /* method（HTTPMethod，可选）: 大小写不敏感枚举归一化为官方大写值；缺失或空白省略。 */ -}}
  {{- $methodAllowed := list "GET" "HEAD" "POST" "PUT" "DELETE" "CONNECT" "OPTIONS" "TRACE" "PATCH" }}
  {{- $method := include "base.string.normalize" (include "base.get" (list . "method")) | trim }}
  {{- if $method }}
    {{- $method = include "base.string.enum" (list $method $methodAllowed) }}
    {{- include "base.field" (list "method" $method "base.string" $methodAllowed) }}
  {{- end }}
{{- end }}
