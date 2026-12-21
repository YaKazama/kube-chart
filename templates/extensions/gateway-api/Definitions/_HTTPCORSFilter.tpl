{{- /*
  渲染 gateway.networking.k8s.io/v1 的 HTTPCORSFilter 字段片段。

  行为 (按 API 字段顺序):
    - allowOrigins (CORSOrigin array，可选): 接受字符串数组或空格/逗号分隔字符串；数组元素必须为非空字符串，字符串拆分后丢弃空段；每项 1～253 字符且匹配 CORSOrigin；去重后最多 64 项。
    - allowCredentials (boolean，可选): 接受原生 bool 或大小写不敏感 true/false 字符串，归一化为小写；显式 false 必须输出。
    - allowMethods (HTTPMethodWithWildcard array，可选): 接受字符串数组或空格/逗号分隔字符串，枚举只接受 GET、HEAD、POST、PUT、DELETE、CONNECT、OPTIONS、TRACE、PATCH、*，输入不区分大小写并归一化为官方拼写；去重后最多 9 项。
    - allowHeaders (HTTPHeaderName array，可选): 数组或空格/逗号分隔字符串，每项 1～256 字符合法 header 名称；去重后最多 64 项。
    - exposeHeaders (HTTPHeaderName array，可选): 同上。
    - maxAge (integer，可选): 不小于 1 的整数；缺失或空白时省略。

  边界: 只接收 HTTPCORSFilter 对象 map；字段类型、列表格式、枚举、格式、数量或正整数范围非法时中断。
  入参: HTTPCORSFilter 对象 map，可包含 allowOrigins、allowCredentials、allowMethods、allowHeaders、exposeHeaders 与 maxAge。
  返回值: 不含父键的 HTTPCORSFilter YAML 字段片段；全部字段为空时返回空内容。

  示例:
    {{- include "gateway-api.definitions.httpCORSFilter" (dict "allowOrigins" "https://app.example.com" "allowMethods" "GET POST" "allowCredentials" false) }}
*/ -}}
{{- define "gateway-api.definitions.httpCORSFilter" -}}
  {{- $const := include "base.env" "" | fromYaml }}

  {{- /* allowOrigins（CORSOrigin array，可选）: 数组或字符串归一化为去重列表，逐项校验长度与 CORSOrigin，最多 64 项。 */ -}}
  {{- $_originsRaw := include "base.get" (list . "allowOrigins") }}
  {{- $allowOrigins := list }}
  {{- if ne (trim $_originsRaw) "" }}
    {{- $_parsed := $_originsRaw | fromYamlArray }}
    {{- $items := list }}
    {{- if ne (include "base.isFromYamlArrayError" $_parsed) "true" }}
      {{- range $_i, $_item := $_parsed }}
        {{- if not (kindIs "string" $_item) }}
          {{- fail (printf "[gateway-api.definitions.httpCORSFilter] allowOrigins[%d]: expected string type, got '%s'" $_i (kindOf $_item)) }}
        {{- end }}
        {{- $_value := trim $_item }}
        {{- if not $_value }}
          {{- fail (printf "[gateway-api.definitions.httpCORSFilter] allowOrigins[%d]: must not be empty" $_i) }}
        {{- end }}
        {{- $items = mustAppend $items $_value }}
      {{- end }}
    {{- else }}
      {{- $_text := include "base.string.normalize" (trim $_originsRaw) | trim }}
      {{- if $_text }}
        {{- $items = include "base.slice.cleanup" (list $_text $const.SPLIT.SPACE_COMMA) | fromYamlArray }}
      {{- end }}
    {{- end }}
    {{- range $_i, $_item := $items }}
      {{- if or (gt (len (splitList "" $_item)) 253) (not (mustRegexMatch $const.GATEWAY.HTTP_ROUTE.CORS_ORIGIN $_item)) }}
        {{- fail (printf "[gateway-api.definitions.httpCORSFilter] allowOrigins[%d]: expected a valid CORSOrigin up to 253 characters" $_i) }}
      {{- end }}
      {{- $allowOrigins = mustAppend $allowOrigins $_item }}
    {{- end }}
    {{- $allowOrigins = mustUniq $allowOrigins }}
    {{- if gt (len $allowOrigins) 64 }}
      {{- fail "[gateway-api.definitions.httpCORSFilter] allowOrigins: expected at most 64 entries" }}
    {{- end }}
  {{- end }}

  {{- /* allowCredentials（boolean，可选）: 归一化为小写布尔文本，显式 false 保留。 */ -}}
  {{- $allowCredentials := include "base.scalar.bool" (include "base.get" (list . "allowCredentials") | trim) }}

  {{- /* allowMethods（HTTPMethodWithWildcard array，可选）: 数组或字符串归一化为官方方法枚举列表，最多 9 项。 */ -}}
  {{- $_methodsRaw := include "base.get" (list . "allowMethods") }}
  {{- $allowMethods := list }}
  {{- if ne (trim $_methodsRaw) "" }}
    {{- $_parsed := $_methodsRaw | fromYamlArray }}
    {{- $items := list }}
    {{- if ne (include "base.isFromYamlArrayError" $_parsed) "true" }}
      {{- range $_i, $_item := $_parsed }}
        {{- if not (kindIs "string" $_item) }}
          {{- fail (printf "[gateway-api.definitions.httpCORSFilter] allowMethods[%d]: expected string type, got '%s'" $_i (kindOf $_item)) }}
        {{- end }}
        {{- $_value := trim $_item }}
        {{- if not $_value }}
          {{- fail (printf "[gateway-api.definitions.httpCORSFilter] allowMethods[%d]: must not be empty" $_i) }}
        {{- end }}
        {{- $items = mustAppend $items $_value }}
      {{- end }}
    {{- else }}
      {{- $_text := include "base.string.normalize" (trim $_methodsRaw) | trim }}
      {{- if $_text }}
        {{- $items = include "base.slice.cleanup" (list $_text $const.SPLIT.SPACE_COMMA) | fromYamlArray }}
      {{- end }}
    {{- end }}
    {{- $allowed := list "GET" "HEAD" "POST" "PUT" "DELETE" "CONNECT" "OPTIONS" "TRACE" "PATCH" "*" }}
    {{- range $_i, $_item := $items }}
      {{- $allowMethods = mustAppend $allowMethods (include "base.string.enum" (list $_item $allowed)) }}
    {{- end }}
    {{- $allowMethods = mustUniq $allowMethods }}
    {{- if gt (len $allowMethods) 9 }}
      {{- fail "[gateway-api.definitions.httpCORSFilter] allowMethods: expected at most 9 entries" }}
    {{- end }}
  {{- end }}

  {{- /* allowHeaders（HTTPHeaderName array，可选）: 数组或字符串归一化为去重列表，逐项校验 header 名称，最多 64 项。 */ -}}
  {{- $_allowHeadersRaw := include "base.get" (list . "allowHeaders") }}
  {{- $allowHeaders := list }}
  {{- if ne (trim $_allowHeadersRaw) "" }}
    {{- $_parsed := $_allowHeadersRaw | fromYamlArray }}
    {{- $items := list }}
    {{- if ne (include "base.isFromYamlArrayError" $_parsed) "true" }}
      {{- range $_i, $_item := $_parsed }}
        {{- if not (kindIs "string" $_item) }}
          {{- fail (printf "[gateway-api.definitions.httpCORSFilter] allowHeaders[%d]: expected string type, got '%s'" $_i (kindOf $_item)) }}
        {{- end }}
        {{- $_value := trim $_item }}
        {{- if not $_value }}
          {{- fail (printf "[gateway-api.definitions.httpCORSFilter] allowHeaders[%d]: must not be empty" $_i) }}
        {{- end }}
        {{- $items = mustAppend $items $_value }}
      {{- end }}
    {{- else }}
      {{- $_text := include "base.string.normalize" (trim $_allowHeadersRaw) | trim }}
      {{- if $_text }}
        {{- $items = include "base.slice.cleanup" (list $_text $const.SPLIT.SPACE_COMMA) | fromYamlArray }}
      {{- end }}
    {{- end }}
    {{- range $_i, $_item := $items }}
      {{- if or (gt (len (splitList "" $_item)) 256) (not (mustRegexMatch $const.GATEWAY.GRPC_ROUTE.HEADER_NAME $_item)) }}
        {{- fail (printf "[gateway-api.definitions.httpCORSFilter] allowHeaders[%d]: expected a valid header name of 1 to 256 characters" $_i) }}
      {{- end }}
      {{- $allowHeaders = mustAppend $allowHeaders $_item }}
    {{- end }}
    {{- $allowHeaders = mustUniq $allowHeaders }}
    {{- if gt (len $allowHeaders) 64 }}
      {{- fail "[gateway-api.definitions.httpCORSFilter] allowHeaders: expected at most 64 entries" }}
    {{- end }}
  {{- end }}

  {{- /* exposeHeaders（HTTPHeaderName array，可选）: 数组或字符串归一化为去重列表，逐项校验 header 名称，最多 64 项。 */ -}}
  {{- $_exposeHeadersRaw := include "base.get" (list . "exposeHeaders") }}
  {{- $exposeHeaders := list }}
  {{- if ne (trim $_exposeHeadersRaw) "" }}
    {{- $_parsed := $_exposeHeadersRaw | fromYamlArray }}
    {{- $items := list }}
    {{- if ne (include "base.isFromYamlArrayError" $_parsed) "true" }}
      {{- range $_i, $_item := $_parsed }}
        {{- if not (kindIs "string" $_item) }}
          {{- fail (printf "[gateway-api.definitions.httpCORSFilter] exposeHeaders[%d]: expected string type, got '%s'" $_i (kindOf $_item)) }}
        {{- end }}
        {{- $_value := trim $_item }}
        {{- if not $_value }}
          {{- fail (printf "[gateway-api.definitions.httpCORSFilter] exposeHeaders[%d]: must not be empty" $_i) }}
        {{- end }}
        {{- $items = mustAppend $items $_value }}
      {{- end }}
    {{- else }}
      {{- $_text := include "base.string.normalize" (trim $_exposeHeadersRaw) | trim }}
      {{- if $_text }}
        {{- $items = include "base.slice.cleanup" (list $_text $const.SPLIT.SPACE_COMMA) | fromYamlArray }}
      {{- end }}
    {{- end }}
    {{- range $_i, $_item := $items }}
      {{- if or (gt (len (splitList "" $_item)) 256) (not (mustRegexMatch $const.GATEWAY.GRPC_ROUTE.HEADER_NAME $_item)) }}
        {{- fail (printf "[gateway-api.definitions.httpCORSFilter] exposeHeaders[%d]: expected a valid header name of 1 to 256 characters" $_i) }}
      {{- end }}
      {{- $exposeHeaders = mustAppend $exposeHeaders $_item }}
    {{- end }}
    {{- $exposeHeaders = mustUniq $exposeHeaders }}
    {{- if gt (len $exposeHeaders) 64 }}
      {{- fail "[gateway-api.definitions.httpCORSFilter] exposeHeaders: expected at most 64 entries" }}
    {{- end }}
  {{- end }}

  {{- /* maxAge（integer，可选）: 不小于 1 的整数。 */ -}}
  {{- $_maxAgeRaw := include "base.get" (list . "maxAge") }}
  {{- $maxAgeText := include "base.scalar.int" (trim $_maxAgeRaw) }}
  {{- $maxAge := 0 }}
  {{- if ne $maxAgeText "" }}
    {{- $maxAge = int (include "base.int.range" (list (int $maxAgeText) 1)) }}
  {{- end }}

  {{- if $allowOrigins }}
    {{- include "base.field" (list "allowOrigins" $allowOrigins "base.slice") }}
  {{- end }}
  {{- if $allowCredentials }}
    {{- include "base.field" (list "allowCredentials" $allowCredentials "base.bool") }}
  {{- end }}
  {{- if $allowMethods }}
    {{- include "base.field" (list "allowMethods" $allowMethods "base.slice") }}
  {{- end }}
  {{- if $allowHeaders }}
    {{- include "base.field" (list "allowHeaders" $allowHeaders "base.slice") }}
  {{- end }}
  {{- if $exposeHeaders }}
    {{- include "base.field" (list "exposeHeaders" $exposeHeaders "base.slice") }}
  {{- end }}
  {{- if ne $maxAgeText "" }}
    {{- include "base.field" (list "maxAge" $maxAge "base.int") }}
  {{- end }}
{{- end }}
