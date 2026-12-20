{{- /*
  渲染 gateway.networking.k8s.io/v1 的 SessionPersistence 字段片段。

  行为 (按 API 字段顺序):
    - absoluteTimeout (Duration，可选): 只接受 GATEWAY.GRPC_ROUTE.DURATION 格式；缺失或空白时省略。
    - type (SessionPersistenceType，可选): 只接受 Cookie 与 Header，输入不区分大小写并归一化为官方值；缺失时不补默认值。
    - cookie (CookieConfig，可选): name 可选且为 1～256 字符合法 CookieName，path 可选且最长 1024 字符，lifetimeType 可选且只接受 Permanent 与 Session（大小写不敏感归一化，缺失时省略）。
    - header (HeaderConfig，可选): name 必填且为 1～256 字符合法 HeaderName。
    - cookie 与 header 互斥，不能同时有值；原生对象不要求 type 与 cookie/header 匹配。
    - cookie.lifetimeType 为 Permanent 时必须提供 absoluteTimeout。

  边界: 只接收已归一化的 SessionPersistence 对象 map；字段类型、枚举、Duration、互斥或条件必填非法时中断；全部字段缺失或空白时返回空内容。
  入参: SessionPersistence 对象 map，可包含 absoluteTimeout、type、cookie 与 header。
  返回值: 不含父键的 SessionPersistence YAML 字段片段。

  示例:
    {{- include "gateway-api.definitions.sessionPersistence" (dict "type" "Cookie" "absoluteTimeout" "1h" "cookie" (dict "name" "session" "lifetimeType" "Permanent")) }}
*/ -}}
{{- define "gateway-api.definitions.sessionPersistence" -}}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $sp := . }}

  {{- /* absoluteTimeout（Duration，可选）: 1～4 段数字+单位，最长 253 字符前的格式由常量校验；空值省略。 */ -}}
  {{- $absoluteTimeout := include "base.string.normalize" (include "base.get" (list $sp "absoluteTimeout")) | trim }}
  {{- if $absoluteTimeout }}
    {{- if not (mustRegexMatch $const.GATEWAY.GRPC_ROUTE.DURATION $absoluteTimeout) }}
      {{- fail "[gateway-api.definitions.sessionPersistence] absoluteTimeout: expected a duration matching the Gateway API Duration format, e.g. 1h30m" }}
    {{- end }}
  {{- end }}

  {{- /* type（SessionPersistenceType，可选）: Cookie 或 Header，输入不区分大小写并归一化。 */ -}}
  {{- $allowedTypes := list "Cookie" "Header" }}
  {{- $type := "" }}
  {{- $_typeRaw := include "base.get" (list $sp "type") }}
  {{- if $_typeRaw }}
    {{- $_typeValue := include "base.string.normalize" $_typeRaw | trim }}
    {{- if $_typeValue }}
      {{- $type = include "base.string.enum" (list $_typeValue $allowedTypes) }}
    {{- end }}
  {{- end }}

  {{- /* cookie（CookieConfig，可选）: name、path、lifetimeType 均可选；空对象按无字段省略。 */ -}}
  {{- $_cookieRaw := include "base.get" (list $sp "cookie") }}
  {{- $cookie := dict }}
  {{- $cookieLifetime := "" }}
  {{- if ne (trim $_cookieRaw) "" }}
    {{- $_cookieParsed := $_cookieRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_cookieParsed) "true" }}
      {{- fail "[gateway-api.definitions.sessionPersistence] cookie: must be object type" }}
    {{- end }}
    {{- if not (kindIs "map" $_cookieParsed) }}
      {{- fail "[gateway-api.definitions.sessionPersistence] cookie: must be object type" }}
    {{- end }}
    {{- if $_cookieParsed }}
      {{- $_cookieNameRaw := include "base.get" (list $_cookieParsed "name") }}
      {{- if $_cookieNameRaw }}
        {{- $cookieName := include "base.string.normalize" $_cookieNameRaw | trim }}
        {{- if $cookieName }}
          {{- if or (gt (len (splitList "" $cookieName)) 256) (not (mustRegexMatch $const.GATEWAY.GRPC_ROUTE.HEADER_NAME $cookieName)) }}
            {{- fail "[gateway-api.definitions.sessionPersistence] cookie.name: expected a valid cookie name of 1 to 256 characters" }}
          {{- end }}
          {{- $_ := set $cookie "name" $cookieName }}
        {{- end }}
      {{- end }}
      {{- $_cookiePathRaw := include "base.get" (list $_cookieParsed "path") }}
      {{- if $_cookiePathRaw }}
        {{- $cookiePath := include "base.string.normalize" $_cookiePathRaw | trim }}
        {{- if $cookiePath }}
          {{- if gt (len (splitList "" $cookiePath)) 1024 }}
            {{- fail "[gateway-api.definitions.sessionPersistence] cookie.path: expected at most 1024 characters" }}
          {{- end }}
          {{- $_ := set $cookie "path" $cookiePath }}
        {{- end }}
      {{- end }}
      {{- $_lifetimeRaw := include "base.get" (list $_cookieParsed "lifetimeType") }}
      {{- if $_lifetimeRaw }}
        {{- $_lifetimeValue := include "base.string.normalize" $_lifetimeRaw | trim }}
        {{- if $_lifetimeValue }}
          {{- $allowedLifetimes := list "Permanent" "Session" }}
          {{- $cookieLifetime = include "base.string.enum" (list $_lifetimeValue $allowedLifetimes) }}
          {{- $_ := set $cookie "lifetimeType" $cookieLifetime }}
        {{- end }}
      {{- end }}
    {{- end }}
  {{- end }}
  {{- if and (eq $cookieLifetime "Permanent") (not $absoluteTimeout) }}
    {{- fail "[gateway-api.definitions.sessionPersistence] absoluteTimeout: required when cookie.lifetimeType is Permanent" }}
  {{- end }}

  {{- /* header（HeaderConfig，可选）: name 必填且为合法 HeaderName。 */ -}}
  {{- $_headerRaw := include "base.get" (list $sp "header") }}
  {{- $header := dict }}
  {{- if ne (trim $_headerRaw) "" }}
    {{- $_headerParsed := $_headerRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_headerParsed) "true" }}
      {{- fail "[gateway-api.definitions.sessionPersistence] header: must be object type" }}
    {{- end }}
    {{- if not (kindIs "map" $_headerParsed) }}
      {{- fail "[gateway-api.definitions.sessionPersistence] header: must be object type" }}
    {{- end }}
    {{- $headerName := include "base.string.normalize" (include "base.get" (list $_headerParsed "name" (dict "required" true))) | trim }}
    {{- if or (not $headerName) (gt (len (splitList "" $headerName)) 256) (not (mustRegexMatch $const.GATEWAY.GRPC_ROUTE.HEADER_NAME $headerName)) }}
      {{- fail "[gateway-api.definitions.sessionPersistence] header.name: expected a valid header name of 1 to 256 characters" }}
    {{- end }}
    {{- $_ := set $header "name" $headerName }}
  {{- end }}
  {{- if and $cookie $header }}
    {{- fail "[gateway-api.definitions.sessionPersistence] cookie: mutually exclusive with header" }}
  {{- end }}

  {{- /* 输出字段（按 API 字段顺序）: absoluteTimeout → type → cookie → header。 */ -}}
  {{- if $absoluteTimeout }}
    {{- include "base.field" (list "absoluteTimeout" (quote $absoluteTimeout) "base.rawString") }}
  {{- end }}
  {{- if $type }}
    {{- include "base.field" (list "type" $type "base.string" $allowedTypes) }}
  {{- end }}
  {{- if $cookie }}
    {{- include "base.field" (list "cookie" $cookie "base.map") }}
  {{- end }}
  {{- if $header }}
    {{- include "base.field" (list "header" $header "base.map") }}
  {{- end }}
{{- end }}


{{- /*
  把 SessionPersistence 字符串简写归一化为对象 map。

  行为:
    - Cookie -> [lifetime][:name][:path][#absoluteTimeout]：type 归一化为 Cookie，: 前最多 3 段依次映射为 cookie.lifetimeType、cookie.name、cookie.path，# 后为 absoluteTimeout。
    - Header -> <name>[#absoluteTimeout]：type 归一化为 Header，# 前为必填 header 名称，# 后为 absoluteTimeout。
    - 类型关键字大小写不敏感；省略段不写入字段。
    - 不校验 Duration、枚举、互斥与必填，由 gateway-api.definitions.sessionPersistence 负责。

  边界: 只解析已解码的字符串简写；类型、格式或 Cookie 段数非法时中断。

  入参: dict，包含字段路径 key 与字符串简写 value。
  返回值: SessionPersistence 对象 map YAML 字符串。

  示例:
    {{- include "gateway-api.definitions.sessionPersistence.normalize" (dict "key" "rules[0].sessionPersistence" "value" "Cookie -> Permanent:session:/#1h") }}
*/ -}}
{{- define "gateway-api.definitions.sessionPersistence.normalize" -}}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $key := .key }}
  {{- $value := trim .value }}
  {{- $cookiePattern := $const.GATEWAY.GRPC_ROUTE.SESSION_PERSISTENCE_COOKIE }}
  {{- $headerPattern := $const.GATEWAY.GRPC_ROUTE.SESSION_PERSISTENCE_HEADER }}
  {{- if mustRegexMatch $cookiePattern $value }}
    {{- $_body := mustRegexReplaceAll $cookiePattern $value "$2" | trim }}
    {{- $_timeout := mustRegexReplaceAll $cookiePattern $value "$3" | trim }}
    {{- $sp := dict "type" "Cookie" }}
    {{- if $_body }}
      {{- $_segments := splitList ":" $_body }}
      {{- if gt (len $_segments) 3 }}
        {{- fail (printf "[gateway-api.definitions.sessionPersistence] %s: invalid Cookie shorthand %q. Expected [lifetime][:name][:path][#absoluteTimeout]" $key $value) }}
      {{- end }}
      {{- $cookie := dict }}
      {{- $_lifetime := trim (index $_segments 0) }}
      {{- if $_lifetime }}
        {{- $_ := set $cookie "lifetimeType" $_lifetime }}
      {{- end }}
      {{- if ge (len $_segments) 2 }}
        {{- $_name := trim (index $_segments 1) }}
        {{- if $_name }}
          {{- $_ := set $cookie "name" $_name }}
        {{- end }}
      {{- end }}
      {{- if ge (len $_segments) 3 }}
        {{- $_path := trim (index $_segments 2) }}
        {{- if $_path }}
          {{- $_ := set $cookie "path" $_path }}
        {{- end }}
      {{- end }}
      {{- if $cookie }}
        {{- $_ := set $sp "cookie" $cookie }}
      {{- end }}
    {{- end }}
    {{- if $_timeout }}
      {{- $_ := set $sp "absoluteTimeout" $_timeout }}
    {{- end }}
    {{- toYaml $sp }}

  {{- else if mustRegexMatch $headerPattern $value }}
    {{- $_name := mustRegexReplaceAll $headerPattern $value "$2" | trim }}
    {{- $_timeout := mustRegexReplaceAll $headerPattern $value "$3" | trim }}
    {{- if not $_name }}
      {{- fail (printf "[gateway-api.definitions.sessionPersistence] %s: header name is required in Header shorthand" $key) }}
    {{- end }}
    {{- $sp := dict "type" "Header" "header" (dict "name" $_name) }}
    {{- if $_timeout }}
      {{- $_ := set $sp "absoluteTimeout" $_timeout }}
    {{- end }}
    {{- toYaml $sp }}

  {{- else }}
    {{- fail (printf "[gateway-api.definitions.sessionPersistence] %s: invalid SessionPersistence %q. Expected Cookie -> ... or Header -> ..." $key $value) }}
  {{- end }}
{{- end }}
