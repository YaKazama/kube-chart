{{- /*
  渲染 Headers 字段片段。

  行为 (按 CRD schema 字段顺序):
    - accessControlAllowCredentials (boolean, 可选): 请求是否可携带用户凭据。
    - accessControlAllowHeaders (string array, 可选): 预检响应中返回的 Access-Control-Request-Headers 允许值。
    - accessControlAllowMethods (string array, 可选): 预检响应中返回的 Access-Control-Request-Method 允许值。
    - accessControlAllowOriginList (string array, 可选): 允许的来源列表，可为通配符 `*`。
    - accessControlAllowOriginListRegex (string array, 可选): 以正则表达式语法书写的允许来源列表（见 Go regexp）。
    - accessControlExposeHeaders (string array, 可选): 预检响应中返回的 Access-Control-Expose-Headers 值。
    - accessControlMaxAge (integer, 可选): 预检请求可被缓存的时间。
    - addVaryHeader (boolean, 可选): 设置 accessControlAllowOriginList 时是否自动添加/更新 Vary 头。
    - allowedHosts (string array, 可选): 允许的完全限定域名列表。
    - browserXssFilter (boolean, 可选): 是否添加值为 `1; mode=block` 的 X-XSS-Protection 头。
    - contentSecurityPolicy (string, 可选): Content-Security-Policy 头的值。
    - contentSecurityPolicyReportOnly (string, 可选): Content-Security-Policy-Report-Only 头的值。
    - contentTypeNosniff (boolean, 可选): 是否添加值为 nosniff 的 X-Content-Type-Options 头。
    - customBrowserXSSValue (string, 可选): 自定义 X-XSS-Protection 头值，优先级高于 browserXssFilter。
    - customFrameOptionsValue (string, 可选): 自定义 X-Frame-Options 头值，优先级高于 frameDeny。
    - customRequestHeaders (object, 可选): 应用到请求的自定义头键值。
    - customResponseHeaders (object, 可选): 应用到响应的自定义头键值。
    - featurePolicy (string, 可选): FeaturePolicy 选项已弃用，请改用 permissionsPolicy。
    - forceSTSHeader (boolean, 可选): 连接为 HTTP 时是否仍添加 STS 头。
    - frameDeny (boolean, 可选): 是否添加值为 DENY 的 X-Frame-Options 头。
    - hostsProxyHeaders (string array, 可选): 可能携带代理主机名的请求头键列表。
    - isDevelopment (boolean, 可选): 开发时是否规避 allowedHosts、SSL、STS 等选项带来的影响。开发环境通常走 HTTP 且为 localhost；若要在开发环境模拟生产的完整 Host 阻断、SSL 重定向与 STS 头，保持 false。
    - permissionsPolicy (string, 可选): Permissions-Policy 头的值，用于控制浏览器特性。
    - publicKey (string, 可选): 用于实现 HPKP 以防伪造证书 MITM 攻击的公钥。
    - referrerPolicy (string, 可选): Referrer-Policy 头的值，用于控制浏览器是否向其他站点转发 Referer 头。
    - sslForceHost (boolean, 可选): sslForceHost 选项已弃用，请改用 redirectRegex。
    - sslHost (string, 可选): sslHost 选项已弃用，请改用 redirectRegex。
    - sslProxyHeaders (object, 可选): 指示请求为有效 HTTPS 的请求头键值对，例如 `"X-Forwarded-Proto": "https"`。
    - sslRedirect (boolean, 可选): sslRedirect 选项已弃用，请使用 entry point 重定向或 redirectScheme。
    - sslTemporaryRedirect (boolean, 可选): sslTemporaryRedirect 选项已弃用，请使用 entry point 重定向或 redirectScheme。
    - stsIncludeSubdomains (boolean, 可选): 是否在 Strict-Transport-Security 头中附加 includeSubDomains 指令。
    - stsPreload (boolean, 可选): 是否在 Strict-Transport-Security 头中附加 preload 标记。
    - stsSeconds (integer, 可选): Strict-Transport-Security 头的 max-age；设为 0 时不输出该头。

  边界:
    - 只输出 Headers 的字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.definitions.headers] 前缀；委托 base.* 时保留其自身前缀。

  入参: Headers map。

  返回值: Headers 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.definitions.headers" (dict "accessControlAllowCredentials" true) }}
*/ -}}
{{- define "traefik.definitions.headers" -}}
  {{- $_const := include "base.env" "" | fromYaml }}

  {{- /* accessControlAllowCredentials（boolean, 可选）: 请求是否可携带用户凭据。 */ -}}
  {{- $accessControlAllowCredentials := include "base.scalar.bool" (include "base.get" (list . "accessControlAllowCredentials") | trim) }}
  {{- if $accessControlAllowCredentials }}
    {{- include "base.field" (list "accessControlAllowCredentials" $accessControlAllowCredentials "base.bool") }}
  {{- end }}

  {{- /* accessControlAllowHeaders（string array, 可选）: 预检响应中返回的 Access-Control-Request-Headers 允许值。 */ -}}
  {{- $_accessControlAllowHeadersParsed := include "base.get" (list . "accessControlAllowHeaders") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_accessControlAllowHeadersParsed) "true" }}
    {{- fail "[traefik.definitions.headers] accessControlAllowHeaders: must be array type" }}
  {{- end }}
  {{- $accessControlAllowHeaders := list }}
  {{- range $index, $_item := $_accessControlAllowHeadersParsed }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail (printf "[traefik.definitions.headers] accessControlAllowHeaders[%d]: must be string type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
    {{- $accessControlAllowHeaders = mustAppend $accessControlAllowHeaders (trim $_item) }}
  {{- end }}
  {{- if $accessControlAllowHeaders }}
    {{- include "base.field" (list "accessControlAllowHeaders" $accessControlAllowHeaders "base.slice") }}
  {{- end }}

  {{- /* accessControlAllowMethods（string array, 可选）: 预检响应中返回的 Access-Control-Request-Method 允许值。 */ -}}
  {{- $_accessControlAllowMethodsParsed := include "base.get" (list . "accessControlAllowMethods") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_accessControlAllowMethodsParsed) "true" }}
    {{- fail "[traefik.definitions.headers] accessControlAllowMethods: must be array type" }}
  {{- end }}
  {{- $accessControlAllowMethods := list }}
  {{- range $index, $_item := $_accessControlAllowMethodsParsed }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail (printf "[traefik.definitions.headers] accessControlAllowMethods[%d]: must be string type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
    {{- $accessControlAllowMethods = mustAppend $accessControlAllowMethods (trim $_item) }}
  {{- end }}
  {{- if $accessControlAllowMethods }}
    {{- include "base.field" (list "accessControlAllowMethods" $accessControlAllowMethods "base.slice") }}
  {{- end }}

  {{- /* accessControlAllowOriginList（string array, 可选）: 允许的来源列表，可为通配符 `*`。 */ -}}
  {{- $_accessControlAllowOriginListParsed := include "base.get" (list . "accessControlAllowOriginList") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_accessControlAllowOriginListParsed) "true" }}
    {{- fail "[traefik.definitions.headers] accessControlAllowOriginList: must be array type" }}
  {{- end }}
  {{- $accessControlAllowOriginList := list }}
  {{- range $index, $_item := $_accessControlAllowOriginListParsed }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail (printf "[traefik.definitions.headers] accessControlAllowOriginList[%d]: must be string type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
    {{- $accessControlAllowOriginList = mustAppend $accessControlAllowOriginList (trim $_item) }}
  {{- end }}
  {{- if $accessControlAllowOriginList }}
    {{- include "base.field" (list "accessControlAllowOriginList" $accessControlAllowOriginList "base.slice") }}
  {{- end }}

  {{- /* accessControlAllowOriginListRegex（string array, 可选）: 以正则表达式语法书写的允许来源列表（见 Go regexp）。 */ -}}
  {{- $_accessControlAllowOriginListRegexParsed := include "base.get" (list . "accessControlAllowOriginListRegex") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_accessControlAllowOriginListRegexParsed) "true" }}
    {{- fail "[traefik.definitions.headers] accessControlAllowOriginListRegex: must be array type" }}
  {{- end }}
  {{- $accessControlAllowOriginListRegex := list }}
  {{- range $index, $_item := $_accessControlAllowOriginListRegexParsed }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail (printf "[traefik.definitions.headers] accessControlAllowOriginListRegex[%d]: must be string type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
    {{- $accessControlAllowOriginListRegex = mustAppend $accessControlAllowOriginListRegex (trim $_item) }}
  {{- end }}
  {{- if $accessControlAllowOriginListRegex }}
    {{- include "base.field" (list "accessControlAllowOriginListRegex" $accessControlAllowOriginListRegex "base.slice") }}
  {{- end }}

  {{- /* accessControlExposeHeaders（string array, 可选）: 预检响应中返回的 Access-Control-Expose-Headers 值。 */ -}}
  {{- $_accessControlExposeHeadersParsed := include "base.get" (list . "accessControlExposeHeaders") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_accessControlExposeHeadersParsed) "true" }}
    {{- fail "[traefik.definitions.headers] accessControlExposeHeaders: must be array type" }}
  {{- end }}
  {{- $accessControlExposeHeaders := list }}
  {{- range $index, $_item := $_accessControlExposeHeadersParsed }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail (printf "[traefik.definitions.headers] accessControlExposeHeaders[%d]: must be string type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
    {{- $accessControlExposeHeaders = mustAppend $accessControlExposeHeaders (trim $_item) }}
  {{- end }}
  {{- if $accessControlExposeHeaders }}
    {{- include "base.field" (list "accessControlExposeHeaders" $accessControlExposeHeaders "base.slice") }}
  {{- end }}

  {{- /* accessControlMaxAge（integer, 可选）: 预检请求可被缓存的时间。 */ -}}
  {{- $_accessControlMaxAgeRaw := include "base.get" (list . "accessControlMaxAge" (dict "allowEmpty" false)) | trim }}
  {{- if $_accessControlMaxAgeRaw }}
    {{- $_accessControlMaxAgeScalar := include "base.scalar" $_accessControlMaxAgeRaw | fromYaml }}
    {{- $_accessControlMaxAgeText := $_accessControlMaxAgeRaw }}
    {{- if mustRegexMatch $_const.TYPES.INT $_accessControlMaxAgeRaw }}
      {{- $_accessControlMaxAgeText = $_accessControlMaxAgeRaw }}

    {{- else if eq $_accessControlMaxAgeScalar.kind "string" }}
      {{- $_accessControlMaxAgeText = trim $_accessControlMaxAgeScalar.value }}

    {{- else if or (eq $_accessControlMaxAgeScalar.kind "int") (eq $_accessControlMaxAgeScalar.kind "int64") (eq $_accessControlMaxAgeScalar.kind "float64") }}
      {{- $_accessControlMaxAgeText = $_accessControlMaxAgeScalar.value }}

    {{- else if ne $_accessControlMaxAgeScalar.kind "invalid" }}
      {{- fail (printf "[traefik.definitions.headers] accessControlMaxAge: must be integer type, got '%s'" $_accessControlMaxAgeScalar.kind) }}
    {{- end }}
    {{- if not (mustRegexMatch $_const.TYPES.INT $_accessControlMaxAgeText) }}
      {{- fail (printf "[traefik.definitions.headers] accessControlMaxAge: must be integer type, got '%s'" $_accessControlMaxAgeText) }}
    {{- end }}
    {{- $accessControlMaxAge := int (include "base.signedInt" $_accessControlMaxAgeText) }}
    {{- include "base.field" (list "accessControlMaxAge" $accessControlMaxAge "base.int") }}
  {{- end }}

  {{- /* addVaryHeader（boolean, 可选）: 设置 accessControlAllowOriginList 时是否自动添加/更新 Vary 头。 */ -}}
  {{- $addVaryHeader := include "base.scalar.bool" (include "base.get" (list . "addVaryHeader") | trim) }}
  {{- if $addVaryHeader }}
    {{- include "base.field" (list "addVaryHeader" $addVaryHeader "base.bool") }}
  {{- end }}

  {{- /* allowedHosts（string array, 可选）: 允许的完全限定域名列表。 */ -}}
  {{- $_allowedHostsParsed := include "base.get" (list . "allowedHosts") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_allowedHostsParsed) "true" }}
    {{- fail "[traefik.definitions.headers] allowedHosts: must be array type" }}
  {{- end }}
  {{- $allowedHosts := list }}
  {{- range $index, $_item := $_allowedHostsParsed }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail (printf "[traefik.definitions.headers] allowedHosts[%d]: must be string type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
    {{- $allowedHosts = mustAppend $allowedHosts (trim $_item) }}
  {{- end }}
  {{- if $allowedHosts }}
    {{- include "base.field" (list "allowedHosts" $allowedHosts "base.slice") }}
  {{- end }}

  {{- /* browserXssFilter（boolean, 可选）: 是否添加值为 `1; mode=block` 的 X-XSS-Protection 头。 */ -}}
  {{- $browserXssFilter := include "base.scalar.bool" (include "base.get" (list . "browserXssFilter") | trim) }}
  {{- if $browserXssFilter }}
    {{- include "base.field" (list "browserXssFilter" $browserXssFilter "base.bool") }}
  {{- end }}

  {{- /* contentSecurityPolicy（string, 可选）: Content-Security-Policy 头的值。 */ -}}
  {{- $contentSecurityPolicy := include "base.string.normalize" (include "base.get" (list . "contentSecurityPolicy")) | trim }}
  {{- if $contentSecurityPolicy }}
    {{- include "base.field" (list "contentSecurityPolicy" $contentSecurityPolicy) }}
  {{- end }}

  {{- /* contentSecurityPolicyReportOnly（string, 可选）: Content-Security-Policy-Report-Only 头的值。 */ -}}
  {{- $contentSecurityPolicyReportOnly := include "base.string.normalize" (include "base.get" (list . "contentSecurityPolicyReportOnly")) | trim }}
  {{- if $contentSecurityPolicyReportOnly }}
    {{- include "base.field" (list "contentSecurityPolicyReportOnly" $contentSecurityPolicyReportOnly) }}
  {{- end }}

  {{- /* contentTypeNosniff（boolean, 可选）: 是否添加值为 nosniff 的 X-Content-Type-Options 头。 */ -}}
  {{- $contentTypeNosniff := include "base.scalar.bool" (include "base.get" (list . "contentTypeNosniff") | trim) }}
  {{- if $contentTypeNosniff }}
    {{- include "base.field" (list "contentTypeNosniff" $contentTypeNosniff "base.bool") }}
  {{- end }}

  {{- /* customBrowserXSSValue（string, 可选）: 自定义 X-XSS-Protection 头值，优先级高于 browserXssFilter。 */ -}}
  {{- $customBrowserXSSValue := include "base.string.normalize" (include "base.get" (list . "customBrowserXSSValue")) | trim }}
  {{- if $customBrowserXSSValue }}
    {{- include "base.field" (list "customBrowserXSSValue" $customBrowserXSSValue) }}
  {{- end }}

  {{- /* customFrameOptionsValue（string, 可选）: 自定义 X-Frame-Options 头值，优先级高于 frameDeny。 */ -}}
  {{- $customFrameOptionsValue := include "base.string.normalize" (include "base.get" (list . "customFrameOptionsValue")) | trim }}
  {{- if $customFrameOptionsValue }}
    {{- include "base.field" (list "customFrameOptionsValue" $customFrameOptionsValue) }}
  {{- end }}

  {{- /* customRequestHeaders（object, 可选）: 应用到请求的自定义头键值。 */ -}}
  {{- $_customRequestHeadersParsed := include "base.get" (list . "customRequestHeaders") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_customRequestHeadersParsed) "true" }}
    {{- fail "[traefik.definitions.headers] customRequestHeaders: must be object type" }}
  {{- end }}
  {{- range $_key, $_value := $_customRequestHeadersParsed }}
    {{- if not (kindIs "string" $_value) }}
      {{- fail (printf "[traefik.definitions.headers] customRequestHeaders.%s: must be string type, got '%s'" $_key (kindOf $_value)) }}
    {{- end }}
  {{- end }}
  {{- if $_customRequestHeadersParsed }}
    {{- include "base.field" (list "customRequestHeaders" $_customRequestHeadersParsed "base.map") }}
  {{- end }}

  {{- /* customResponseHeaders（object, 可选）: 应用到响应的自定义头键值。 */ -}}
  {{- $_customResponseHeadersParsed := include "base.get" (list . "customResponseHeaders") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_customResponseHeadersParsed) "true" }}
    {{- fail "[traefik.definitions.headers] customResponseHeaders: must be object type" }}
  {{- end }}
  {{- range $_key, $_value := $_customResponseHeadersParsed }}
    {{- if not (kindIs "string" $_value) }}
      {{- fail (printf "[traefik.definitions.headers] customResponseHeaders.%s: must be string type, got '%s'" $_key (kindOf $_value)) }}
    {{- end }}
  {{- end }}
  {{- if $_customResponseHeadersParsed }}
    {{- include "base.field" (list "customResponseHeaders" $_customResponseHeadersParsed "base.map") }}
  {{- end }}

  {{- /* featurePolicy（string, 可选）: FeaturePolicy 选项已弃用，请改用 permissionsPolicy。 */ -}}
  {{- $featurePolicy := include "base.string.normalize" (include "base.get" (list . "featurePolicy")) | trim }}
  {{- if $featurePolicy }}
    {{- include "base.field" (list "featurePolicy" $featurePolicy) }}
  {{- end }}

  {{- /* forceSTSHeader（boolean, 可选）: 连接为 HTTP 时是否仍添加 STS 头。 */ -}}
  {{- $forceSTSHeader := include "base.scalar.bool" (include "base.get" (list . "forceSTSHeader") | trim) }}
  {{- if $forceSTSHeader }}
    {{- include "base.field" (list "forceSTSHeader" $forceSTSHeader "base.bool") }}
  {{- end }}

  {{- /* frameDeny（boolean, 可选）: 是否添加值为 DENY 的 X-Frame-Options 头。 */ -}}
  {{- $frameDeny := include "base.scalar.bool" (include "base.get" (list . "frameDeny") | trim) }}
  {{- if $frameDeny }}
    {{- include "base.field" (list "frameDeny" $frameDeny "base.bool") }}
  {{- end }}

  {{- /* hostsProxyHeaders（string array, 可选）: 可能携带代理主机名的请求头键列表。 */ -}}
  {{- $_hostsProxyHeadersParsed := include "base.get" (list . "hostsProxyHeaders") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_hostsProxyHeadersParsed) "true" }}
    {{- fail "[traefik.definitions.headers] hostsProxyHeaders: must be array type" }}
  {{- end }}
  {{- $hostsProxyHeaders := list }}
  {{- range $index, $_item := $_hostsProxyHeadersParsed }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail (printf "[traefik.definitions.headers] hostsProxyHeaders[%d]: must be string type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
    {{- $hostsProxyHeaders = mustAppend $hostsProxyHeaders (trim $_item) }}
  {{- end }}
  {{- if $hostsProxyHeaders }}
    {{- include "base.field" (list "hostsProxyHeaders" $hostsProxyHeaders "base.slice") }}
  {{- end }}

  {{- /* isDevelopment（boolean, 可选）: 开发时是否规避 allowedHosts、SSL、STS 等选项带来的影响。开发环境通常走 HTTP 且为 localhost；若要在开发环境模拟生产的完整 Host 阻断、SSL 重定向与 STS 头，保持 false。 */ -}}
  {{- $isDevelopment := include "base.scalar.bool" (include "base.get" (list . "isDevelopment") | trim) }}
  {{- if $isDevelopment }}
    {{- include "base.field" (list "isDevelopment" $isDevelopment "base.bool") }}
  {{- end }}

  {{- /* permissionsPolicy（string, 可选）: Permissions-Policy 头的值，用于控制浏览器特性。 */ -}}
  {{- $permissionsPolicy := include "base.string.normalize" (include "base.get" (list . "permissionsPolicy")) | trim }}
  {{- if $permissionsPolicy }}
    {{- include "base.field" (list "permissionsPolicy" $permissionsPolicy) }}
  {{- end }}

  {{- /* publicKey（string, 可选）: 用于实现 HPKP 以防伪造证书 MITM 攻击的公钥。 */ -}}
  {{- $publicKey := include "base.string.normalize" (include "base.get" (list . "publicKey")) | trim }}
  {{- if $publicKey }}
    {{- include "base.field" (list "publicKey" $publicKey) }}
  {{- end }}

  {{- /* referrerPolicy（string, 可选）: Referrer-Policy 头的值，用于控制浏览器是否向其他站点转发 Referer 头。 */ -}}
  {{- $referrerPolicy := include "base.string.normalize" (include "base.get" (list . "referrerPolicy")) | trim }}
  {{- if $referrerPolicy }}
    {{- include "base.field" (list "referrerPolicy" $referrerPolicy) }}
  {{- end }}

  {{- /* sslForceHost（boolean, 可选）: sslForceHost 选项已弃用，请改用 redirectRegex。 */ -}}
  {{- $sslForceHost := include "base.scalar.bool" (include "base.get" (list . "sslForceHost") | trim) }}
  {{- if $sslForceHost }}
    {{- include "base.field" (list "sslForceHost" $sslForceHost "base.bool") }}
  {{- end }}

  {{- /* sslHost（string, 可选）: sslHost 选项已弃用，请改用 redirectRegex。 */ -}}
  {{- $sslHost := include "base.string.normalize" (include "base.get" (list . "sslHost")) | trim }}
  {{- if $sslHost }}
    {{- include "base.field" (list "sslHost" $sslHost) }}
  {{- end }}

  {{- /* sslProxyHeaders（object, 可选）: 指示请求为有效 HTTPS 的请求头键值对，例如 `"X-Forwarded-Proto": "https"`。 */ -}}
  {{- $_sslProxyHeadersParsed := include "base.get" (list . "sslProxyHeaders") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_sslProxyHeadersParsed) "true" }}
    {{- fail "[traefik.definitions.headers] sslProxyHeaders: must be object type" }}
  {{- end }}
  {{- range $_key, $_value := $_sslProxyHeadersParsed }}
    {{- if not (kindIs "string" $_value) }}
      {{- fail (printf "[traefik.definitions.headers] sslProxyHeaders.%s: must be string type, got '%s'" $_key (kindOf $_value)) }}
    {{- end }}
  {{- end }}
  {{- if $_sslProxyHeadersParsed }}
    {{- include "base.field" (list "sslProxyHeaders" $_sslProxyHeadersParsed "base.map") }}
  {{- end }}

  {{- /* sslRedirect（boolean, 可选）: sslRedirect 选项已弃用，请使用 entry point 重定向或 redirectScheme。 */ -}}
  {{- $sslRedirect := include "base.scalar.bool" (include "base.get" (list . "sslRedirect") | trim) }}
  {{- if $sslRedirect }}
    {{- include "base.field" (list "sslRedirect" $sslRedirect "base.bool") }}
  {{- end }}

  {{- /* sslTemporaryRedirect（boolean, 可选）: sslTemporaryRedirect 选项已弃用，请使用 entry point 重定向或 redirectScheme。 */ -}}
  {{- $sslTemporaryRedirect := include "base.scalar.bool" (include "base.get" (list . "sslTemporaryRedirect") | trim) }}
  {{- if $sslTemporaryRedirect }}
    {{- include "base.field" (list "sslTemporaryRedirect" $sslTemporaryRedirect "base.bool") }}
  {{- end }}

  {{- /* stsIncludeSubdomains（boolean, 可选）: 是否在 Strict-Transport-Security 头中附加 includeSubDomains 指令。 */ -}}
  {{- $stsIncludeSubdomains := include "base.scalar.bool" (include "base.get" (list . "stsIncludeSubdomains") | trim) }}
  {{- if $stsIncludeSubdomains }}
    {{- include "base.field" (list "stsIncludeSubdomains" $stsIncludeSubdomains "base.bool") }}
  {{- end }}

  {{- /* stsPreload（boolean, 可选）: 是否在 Strict-Transport-Security 头中附加 preload 标记。 */ -}}
  {{- $stsPreload := include "base.scalar.bool" (include "base.get" (list . "stsPreload") | trim) }}
  {{- if $stsPreload }}
    {{- include "base.field" (list "stsPreload" $stsPreload "base.bool") }}
  {{- end }}

  {{- /* stsSeconds（integer, 可选）: Strict-Transport-Security 头的 max-age；设为 0 时不输出该头。 */ -}}
  {{- $_stsSecondsRaw := include "base.get" (list . "stsSeconds" (dict "allowEmpty" false)) | trim }}
  {{- if $_stsSecondsRaw }}
    {{- $_stsSecondsScalar := include "base.scalar" $_stsSecondsRaw | fromYaml }}
    {{- $_stsSecondsText := $_stsSecondsRaw }}
    {{- if mustRegexMatch $_const.TYPES.INT $_stsSecondsRaw }}
      {{- $_stsSecondsText = $_stsSecondsRaw }}

    {{- else if eq $_stsSecondsScalar.kind "string" }}
      {{- $_stsSecondsText = trim $_stsSecondsScalar.value }}

    {{- else if or (eq $_stsSecondsScalar.kind "int") (eq $_stsSecondsScalar.kind "int64") (eq $_stsSecondsScalar.kind "float64") }}
      {{- $_stsSecondsText = $_stsSecondsScalar.value }}

    {{- else if ne $_stsSecondsScalar.kind "invalid" }}
      {{- fail (printf "[traefik.definitions.headers] stsSeconds: must be integer type, got '%s'" $_stsSecondsScalar.kind) }}
    {{- end }}
    {{- if not (mustRegexMatch $_const.TYPES.INT $_stsSecondsText) }}
      {{- fail (printf "[traefik.definitions.headers] stsSeconds: must be integer type, got '%s'" $_stsSecondsText) }}
    {{- end }}
    {{- $stsSeconds := int (include "base.signedInt" $_stsSecondsText) }}
    {{- if lt $stsSeconds 0 }}
      {{- fail (printf "[traefik.definitions.headers] stsSeconds: minimum is 0, got '%d'" $stsSeconds) }}
    {{- end }}
    {{- $_ := include "base.int.range" (list $stsSeconds 0) }}
    {{- include "base.field" (list "stsSeconds" $stsSeconds "base.int") }}
  {{- end }}
{{- end }}
