{{- /*
  渲染 ForwardAuth 字段片段。

  行为 (按 CRD schema 字段顺序):
    - addAuthCookiesToResponse (string array, 可选): 从认证服务器响应复制到客户端响应的 Cookie 列表。
    - address (string, 可选): 认证服务器地址。
    - authRequestHeaders (string array, 可选): 从请求复制到认证服务器的头列表；未设置或为空时透传所有请求头。
    - authResponseHeaders (string array, 可选): 从认证服务器响应复制并设置到转发请求上的头列表，会替换已存在的同名头。
    - authResponseHeadersRegex (string, 可选): 匹配要复制的认证服务器响应头的正则；匹配到的头会被先剥离，再设置到转发请求上。
    - authSigninURL (string, 可选): 认证服务器返回 401 Unauthorized 时重定向到的 URL。
    - forwardBody (boolean, 可选): 是否把请求体发送给认证服务器。
    - headerField (string, 可选): 存放已认证用户的请求头字段名。
    - maxBodySize (integer, 可选): 允许转发到认证服务器的最大请求体字节数。
    - maxResponseBodySize (integer, 可选): 认证服务器响应允许的最大字节数。
    - preserveLocationHeader (boolean, 可选): 是否把 Location 头原样转发给客户端，还是用认证服务器域名加前缀。
    - preserveRequestMethod (boolean, 可选): 转发请求到认证服务器时是否保留原始请求方法。
    - tls (TLS, 可选): 保护与认证服务器连接的 TLS 配置。
    - trustForwardHeader (boolean, 可选): 是否信任（转发）所有 X-Forwarded-* 头。已弃用：请在 EntryPoint 级使用 forwardedHeaders.trustedIPs，并在本中间件设置 trustForwardHeader 为 true。

  边界:
    - 只输出 ForwardAuth 的字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.definitions.forwardAuth] 前缀；委托 base.* 时保留其自身前缀。

  入参: ForwardAuth map。

  返回值: ForwardAuth 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.definitions.forwardAuth" (dict "addAuthCookiesToResponse" (list "example")) }}
*/ -}}
{{- define "traefik.definitions.forwardAuth" -}}
  {{- $_const := include "base.env" "" | fromYaml }}

  {{- /* addAuthCookiesToResponse（string array, 可选）: 从认证服务器响应复制到客户端响应的 Cookie 列表。 */ -}}
  {{- $_addAuthCookiesToResponseParsed := include "base.get" (list . "addAuthCookiesToResponse") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_addAuthCookiesToResponseParsed) "true" }}
    {{- fail "[traefik.definitions.forwardAuth] addAuthCookiesToResponse: must be array type" }}
  {{- end }}
  {{- $addAuthCookiesToResponse := list }}
  {{- range $index, $_item := $_addAuthCookiesToResponseParsed }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail (printf "[traefik.definitions.forwardAuth] addAuthCookiesToResponse[%d]: must be string type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
    {{- $addAuthCookiesToResponse = mustAppend $addAuthCookiesToResponse (trim $_item) }}
  {{- end }}
  {{- if $addAuthCookiesToResponse }}
    {{- include "base.field" (list "addAuthCookiesToResponse" $addAuthCookiesToResponse "base.slice") }}
  {{- end }}

  {{- /* address（string, 可选）: 认证服务器地址。 */ -}}
  {{- $address := include "base.string.normalize" (include "base.get" (list . "address")) | trim }}
  {{- if $address }}
    {{- include "base.field" (list "address" $address) }}
  {{- end }}

  {{- /* authRequestHeaders（string array, 可选）: 从请求复制到认证服务器的头列表；未设置或为空时透传所有请求头。 */ -}}
  {{- $_authRequestHeadersParsed := include "base.get" (list . "authRequestHeaders") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_authRequestHeadersParsed) "true" }}
    {{- fail "[traefik.definitions.forwardAuth] authRequestHeaders: must be array type" }}
  {{- end }}
  {{- $authRequestHeaders := list }}
  {{- range $index, $_item := $_authRequestHeadersParsed }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail (printf "[traefik.definitions.forwardAuth] authRequestHeaders[%d]: must be string type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
    {{- $authRequestHeaders = mustAppend $authRequestHeaders (trim $_item) }}
  {{- end }}
  {{- if $authRequestHeaders }}
    {{- include "base.field" (list "authRequestHeaders" $authRequestHeaders "base.slice") }}
  {{- end }}

  {{- /* authResponseHeaders（string array, 可选）: 从认证服务器响应复制并设置到转发请求上的头列表，会替换已存在的同名头。 */ -}}
  {{- $_authResponseHeadersParsed := include "base.get" (list . "authResponseHeaders") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_authResponseHeadersParsed) "true" }}
    {{- fail "[traefik.definitions.forwardAuth] authResponseHeaders: must be array type" }}
  {{- end }}
  {{- $authResponseHeaders := list }}
  {{- range $index, $_item := $_authResponseHeadersParsed }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail (printf "[traefik.definitions.forwardAuth] authResponseHeaders[%d]: must be string type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
    {{- $authResponseHeaders = mustAppend $authResponseHeaders (trim $_item) }}
  {{- end }}
  {{- if $authResponseHeaders }}
    {{- include "base.field" (list "authResponseHeaders" $authResponseHeaders "base.slice") }}
  {{- end }}

  {{- /* authResponseHeadersRegex（string, 可选）: 匹配要复制的认证服务器响应头的正则；匹配到的头会被先剥离，再设置到转发请求上。 */ -}}
  {{- $authResponseHeadersRegex := include "base.string.normalize" (include "base.get" (list . "authResponseHeadersRegex")) | trim }}
  {{- if $authResponseHeadersRegex }}
    {{- include "base.field" (list "authResponseHeadersRegex" $authResponseHeadersRegex) }}
  {{- end }}

  {{- /* authSigninURL（string, 可选）: 认证服务器返回 401 Unauthorized 时重定向到的 URL。 */ -}}
  {{- $authSigninURL := include "base.string.normalize" (include "base.get" (list . "authSigninURL")) | trim }}
  {{- if $authSigninURL }}
    {{- include "base.field" (list "authSigninURL" $authSigninURL) }}
  {{- end }}

  {{- /* forwardBody（boolean, 可选）: 是否把请求体发送给认证服务器。 */ -}}
  {{- $forwardBody := include "base.scalar.bool" (include "base.get" (list . "forwardBody") | trim) }}
  {{- if $forwardBody }}
    {{- include "base.field" (list "forwardBody" $forwardBody "base.bool") }}
  {{- end }}

  {{- /* headerField（string, 可选）: 存放已认证用户的请求头字段名。 */ -}}
  {{- $headerField := include "base.string.normalize" (include "base.get" (list . "headerField")) | trim }}
  {{- if $headerField }}
    {{- include "base.field" (list "headerField" $headerField) }}
  {{- end }}

  {{- /* maxBodySize（integer, 可选）: 允许转发到认证服务器的最大请求体字节数。 */ -}}
  {{- $_maxBodySizeRaw := include "base.get" (list . "maxBodySize" (dict "allowEmpty" false)) | trim }}
  {{- if $_maxBodySizeRaw }}
    {{- $_maxBodySizeScalar := include "base.scalar" $_maxBodySizeRaw | fromYaml }}
    {{- $_maxBodySizeText := $_maxBodySizeRaw }}
    {{- if mustRegexMatch $_const.TYPES.INT $_maxBodySizeRaw }}
      {{- $_maxBodySizeText = $_maxBodySizeRaw }}

    {{- else if eq $_maxBodySizeScalar.kind "string" }}
      {{- $_maxBodySizeText = trim $_maxBodySizeScalar.value }}

    {{- else if or (eq $_maxBodySizeScalar.kind "int") (eq $_maxBodySizeScalar.kind "int64") (eq $_maxBodySizeScalar.kind "float64") }}
      {{- $_maxBodySizeText = $_maxBodySizeScalar.value }}

    {{- else if ne $_maxBodySizeScalar.kind "invalid" }}
      {{- fail (printf "[traefik.definitions.forwardAuth] maxBodySize: must be integer type, got '%s'" $_maxBodySizeScalar.kind) }}
    {{- end }}
    {{- if not (mustRegexMatch $_const.TYPES.INT $_maxBodySizeText) }}
      {{- fail (printf "[traefik.definitions.forwardAuth] maxBodySize: must be integer type, got '%s'" $_maxBodySizeText) }}
    {{- end }}
    {{- $maxBodySize := int (include "base.signedInt" $_maxBodySizeText) }}
    {{- include "base.field" (list "maxBodySize" $maxBodySize "base.int") }}
  {{- end }}

  {{- /* maxResponseBodySize（integer, 可选）: 认证服务器响应允许的最大字节数。 */ -}}
  {{- $_maxResponseBodySizeRaw := include "base.get" (list . "maxResponseBodySize" (dict "allowEmpty" false)) | trim }}
  {{- if $_maxResponseBodySizeRaw }}
    {{- $_maxResponseBodySizeScalar := include "base.scalar" $_maxResponseBodySizeRaw | fromYaml }}
    {{- $_maxResponseBodySizeText := $_maxResponseBodySizeRaw }}
    {{- if mustRegexMatch $_const.TYPES.INT $_maxResponseBodySizeRaw }}
      {{- $_maxResponseBodySizeText = $_maxResponseBodySizeRaw }}

    {{- else if eq $_maxResponseBodySizeScalar.kind "string" }}
      {{- $_maxResponseBodySizeText = trim $_maxResponseBodySizeScalar.value }}

    {{- else if or (eq $_maxResponseBodySizeScalar.kind "int") (eq $_maxResponseBodySizeScalar.kind "int64") (eq $_maxResponseBodySizeScalar.kind "float64") }}
      {{- $_maxResponseBodySizeText = $_maxResponseBodySizeScalar.value }}

    {{- else if ne $_maxResponseBodySizeScalar.kind "invalid" }}
      {{- fail (printf "[traefik.definitions.forwardAuth] maxResponseBodySize: must be integer type, got '%s'" $_maxResponseBodySizeScalar.kind) }}
    {{- end }}
    {{- if not (mustRegexMatch $_const.TYPES.INT $_maxResponseBodySizeText) }}
      {{- fail (printf "[traefik.definitions.forwardAuth] maxResponseBodySize: must be integer type, got '%s'" $_maxResponseBodySizeText) }}
    {{- end }}
    {{- $maxResponseBodySize := int (include "base.signedInt" $_maxResponseBodySizeText) }}
    {{- include "base.field" (list "maxResponseBodySize" $maxResponseBodySize "base.int") }}
  {{- end }}

  {{- /* preserveLocationHeader（boolean, 可选）: 是否把 Location 头原样转发给客户端，还是用认证服务器域名加前缀。 */ -}}
  {{- $preserveLocationHeader := include "base.scalar.bool" (include "base.get" (list . "preserveLocationHeader") | trim) }}
  {{- if $preserveLocationHeader }}
    {{- include "base.field" (list "preserveLocationHeader" $preserveLocationHeader "base.bool") }}
  {{- end }}

  {{- /* preserveRequestMethod（boolean, 可选）: 转发请求到认证服务器时是否保留原始请求方法。 */ -}}
  {{- $preserveRequestMethod := include "base.scalar.bool" (include "base.get" (list . "preserveRequestMethod") | trim) }}
  {{- if $preserveRequestMethod }}
    {{- include "base.field" (list "preserveRequestMethod" $preserveRequestMethod "base.bool") }}
  {{- end }}

  {{- /* tls（TLS, 可选）: 保护与认证服务器连接的 TLS 配置。 */ -}}
  {{- $_tlsRaw := include "base.get" (list . "tls") | trim }}
  {{- if $_tlsRaw }}
    {{- $_tlsParsed := $_tlsRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_tlsParsed) "true" }}
      {{- fail "[traefik.definitions.forwardAuth] tls: must be object type" }}
    {{- end }}
    {{- $_tlsRendered := include "traefik.definitions.forwardAuthTLS" $_tlsParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_tlsRendered) "true" }}
      {{- fail "[traefik.definitions.forwardAuth] tls: traefik.definitions.forwardAuthTLS returned invalid YAML" }}
    {{- end }}
    {{- if $_tlsRendered }}
      {{- include "base.field" (list "tls" $_tlsRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* trustForwardHeader（boolean, 可选）: 是否信任（转发）所有 X-Forwarded-* 头。已弃用：请在 EntryPoint 级使用 forwardedHeaders.trustedIPs，并在本中间件设置 trustForwardHeader 为 true。 */ -}}
  {{- $trustForwardHeader := include "base.scalar.bool" (include "base.get" (list . "trustForwardHeader") | trim) }}
  {{- if $trustForwardHeader }}
    {{- include "base.field" (list "trustForwardHeader" $trustForwardHeader "base.bool") }}
  {{- end }}
{{- end }}
