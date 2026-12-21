{{- /*
  渲染 gateway.networking.k8s.io/v1 的 HTTPRequestRedirectFilter 字段片段。

  行为 (按 API 字段顺序):
    - scheme (string，可选): 只接受 http 与 https，输入不区分大小写并归一化为官方值；缺失或空白时省略。
    - hostname (PreciseHostname，可选): 去除首尾空白并转小写，长度 1～253 字符且匹配 PreciseHostname；缺失或空白时省略。
    - path (HTTPPathModifier，可选): 委托 gateway-api.definitions.httpPathModifier 渲染；缺失或空白时省略。
    - port (PortNumber，可选): 1～65535 整数。
    - statusCode (integer，可选): 只接受 301、302、303、307 与 308；缺失或空白时省略。

  边界: 只接收已归一化的 HTTPRequestRedirectFilter 对象 map，不接受字符串简写；字符串简写由 gateway-api.definitions.httpRequestRedirectFilter.normalize 归一化；字段类型、枚举、范围或子模板输出非法时中断。
  入参: HTTPRequestRedirectFilter 对象 map，可包含 scheme、hostname、path、port 与 statusCode。
  返回值: 不含父键的 HTTPRequestRedirectFilter YAML 字段片段；全部字段为空时返回空内容。

  示例:
    {{- include "gateway-api.definitions.httpRequestRedirectFilter" (dict "scheme" "https" "hostname" "example.com" "statusCode" 301) }}
*/ -}}
{{- define "gateway-api.definitions.httpRequestRedirectFilter" -}}
  {{- $const := include "base.env" "" | fromYaml }}

  {{- /* scheme（string，可选）: 重定向协议枚举，输入不区分大小写并归一化；缺失或空白省略。 */ -}}
  {{- $schemeAllowed := list "http" "https" }}
  {{- $scheme := include "base.string.normalize" (include "base.get" (list . "scheme")) | trim }}
  {{- if $scheme }}
    {{- $scheme = include "base.string.enum" (list $scheme $schemeAllowed) }}
  {{- end }}

  {{- /* hostname（PreciseHostname，可选）: 去除首尾空白并转小写，校验非空、长度与格式。 */ -}}
  {{- $hostname := include "base.string.normalize" (include "base.get" (list . "hostname")) | trim | lower }}
  {{- if $hostname }}
    {{- if or (gt (len $hostname) 253) (not (mustRegexMatch $const.GATEWAY.BACKEND_TLS_POLICY.PRECISE_HOSTNAME $hostname)) }}
      {{- fail "[gateway-api.definitions.httpRequestRedirectFilter] hostname: expected a PreciseHostname of 1 to 253 characters" }}
    {{- end }}
  {{- end }}

  {{- /* path（HTTPPathModifier，可选）: 仅接受对象，委托 gateway-api.definitions.httpPathModifier 校验并渲染。 */ -}}
  {{- $path := dict }}
  {{- $_pathRaw := include "base.get" (list . "path") }}
  {{- if ne (trim $_pathRaw) "" }}
    {{- $_pathParsed := $_pathRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_pathParsed) "true" }}
      {{- fail "[gateway-api.definitions.httpRequestRedirectFilter] path: must be object type" }}
    {{- end }}
    {{- if not (kindIs "map" $_pathParsed) }}
      {{- fail "[gateway-api.definitions.httpRequestRedirectFilter] path: must be object type" }}
    {{- end }}
    {{- $_pathRendered := include "gateway-api.definitions.httpPathModifier" $_pathParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_pathRendered) "true" }}
      {{- fail "[gateway-api.definitions.httpRequestRedirectFilter] path: gateway-api.definitions.httpPathModifier returned invalid YAML" }}
    {{- end }}
    {{- if empty $_pathRendered }}
      {{- fail "[gateway-api.definitions.httpRequestRedirectFilter] path: gateway-api.definitions.httpPathModifier returned empty output" }}
    {{- end }}
    {{- $path = $_pathRendered }}
  {{- end }}

  {{- /* port（PortNumber，可选）: 1～65535 端口号。 */ -}}
  {{- $port := include "base.scalar.int" (include "base.get" (list . "port" (dict "allowEmpty" false))) }}
  {{- $portValue := "" }}
  {{- if ne $port "" }}
    {{- $portValue = include "base.port" $port }}
  {{- end }}

  {{- /* statusCode（integer，可选）: 301、302、303、307 或 308 枚举。 */ -}}
  {{- $statusAllowed := list "301" "302" "303" "307" "308" }}
  {{- $statusText := include "base.scalar.int" (include "base.get" (list . "statusCode" (dict "allowEmpty" false))) }}
  {{- $statusValue := 0 }}
  {{- if ne $statusText "" }}
    {{- if not (has $statusText $statusAllowed) }}
      {{- fail (printf "[gateway-api.definitions.httpRequestRedirectFilter] statusCode: expected one of %v, got '%s'" $statusAllowed $statusText) }}
    {{- end }}
    {{- $statusValue = int $statusText }}
  {{- end }}

  {{- if $scheme }}
    {{- include "base.field" (list "scheme" $scheme "base.string" $schemeAllowed) }}
  {{- end }}
  {{- if $hostname }}
    {{- include "base.field" (list "hostname" (quote $hostname) "base.rawString") }}
  {{- end }}
  {{- if $path }}
    {{- include "base.field" (list "path" $path "base.map") }}
  {{- end }}
  {{- if ne $portValue "" }}
    {{- include "base.field" (list "port" $portValue "base.int") }}
  {{- end }}
  {{- if ne $statusText "" }}
    {{- include "base.field" (list "statusCode" $statusValue "base.int") }}
  {{- end }}
{{- end }}


{{- /*
  把 HTTPRequestRedirectFilter 字符串简写归一化为对象 map。

  行为:
    - 使用 GATEWAY.HTTP_ROUTE.REDIRECT 匹配 [scheme:][hostname][@<path type>[<value>]][:port][#statusCode]。
    - scheme、hostname、port、statusCode 为非空捕获时写入；路径段委托 gateway-api.definitions.httpPathModifier.normalize 解析为 path 对象。
    - 不校验枚举、范围与路径内容，由 gateway-api.definitions.httpRequestRedirectFilter 负责。

  边界: 只解析已解码的字符串简写；格式不匹配、路径段非法或未产生任何字段时中断。

  入参: dict，包含字段路径 key 与字符串简写 value。
  返回值: HTTPRequestRedirectFilter 对象 map 的 YAML 字符串。

  示例:
    {{- include "gateway-api.definitions.httpRequestRedirectFilter.normalize" (dict "key" "filters[0].requestRedirect" "value" "https:example.com@ReplacePrefixMatch[/new]:443#301") }}
*/ -}}
{{- define "gateway-api.definitions.httpRequestRedirectFilter.normalize" -}}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $key := .key }}
  {{- $value := trim .value }}
  {{- $pattern := $const.GATEWAY.HTTP_ROUTE.REDIRECT }}
  {{- if not (mustRegexMatch $pattern $value) }}
    {{- fail (printf "[gateway-api.definitions.httpRequestRedirectFilter] %s: invalid HTTPRequestRedirectFilter %q. Expected [scheme:][hostname][@<path type>[<value>]][:port][#statusCode]" $key $value) }}
  {{- end }}
  {{- $redirect := dict }}
  {{- $_scheme := mustRegexReplaceAll $pattern $value "$1" | trim }}
  {{- if $_scheme }}
    {{- $_ := set $redirect "scheme" $_scheme }}
  {{- end }}
  {{- $_hostname := mustRegexReplaceAll $pattern $value "$2" | trim }}
  {{- if $_hostname }}
    {{- $_ := set $redirect "hostname" $_hostname }}
  {{- end }}
  {{- $_pathSegment := mustRegexReplaceAll $pattern $value "$3" | trim }}
  {{- if $_pathSegment }}
    {{- $_path := include "gateway-api.definitions.httpPathModifier.normalize" (dict "key" (printf "%s.path" $key) "value" $_pathSegment) | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_path) "true" }}
      {{- fail (printf "[gateway-api.definitions.httpRequestRedirectFilter] %s: gateway-api.definitions.httpPathModifier.normalize returned invalid YAML" $key) }}
    {{- end }}
    {{- $_ := set $redirect "path" $_path }}
  {{- end }}
  {{- $_port := mustRegexReplaceAll $pattern $value "$4" | trim }}
  {{- if $_port }}
    {{- $_ := set $redirect "port" $_port }}
  {{- end }}
  {{- $_status := mustRegexReplaceAll $pattern $value "$5" | trim }}
  {{- if $_status }}
    {{- $_ := set $redirect "statusCode" $_status }}
  {{- end }}
  {{- if not $redirect }}
    {{- fail (printf "[gateway-api.definitions.httpRequestRedirectFilter] %s: redirect shorthand must not be empty" $key) }}
  {{- end }}
  {{- toYaml $redirect }}
{{- end }}
