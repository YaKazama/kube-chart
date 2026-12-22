{{- /*
  渲染 gateway.networking.k8s.io/v1 的 HTTPRouteFilter 字段片段。

  行为 (按 API 字段顺序):
    - type (HTTPRouteFilterType，必填): 只接受 RequestHeaderModifier、ResponseHeaderModifier、RequestMirror、RequestRedirect、URLRewrite、CORS、ExternalAuth 与 ExtensionRef，输入不区分大小写并归一化为官方值。
    - requestHeaderModifier (HTTPHeaderFilter，可选): 委托 gateway-api.definitions.httpHeaderFilter 渲染。
    - responseHeaderModifier (HTTPHeaderFilter，可选): 委托 gateway-api.definitions.httpHeaderFilter 渲染。
    - requestMirror (HTTPRequestMirrorFilter，可选): 委托 gateway-api.definitions.httpRequestMirrorFilter 渲染。
    - requestRedirect (HTTPRequestRedirectFilter，可选): 委托 gateway-api.definitions.httpRequestRedirectFilter 渲染。
    - urlRewrite (HTTPURLRewriteFilter，可选): 委托 gateway-api.definitions.httpURLRewriteFilter 渲染。
    - cors (HTTPCORSFilter，可选): 委托 gateway-api.definitions.httpCORSFilter 渲染。
    - externalAuth (HTTPExternalAuthFilter，可选): 委托 gateway-api.definitions.httpExternalAuthFilter 渲染。
    - extensionRef (LocalObjectReference，可选): 委托 gateway-api.definitions.localObjectReference 渲染。
    - 八个配置字段互斥唯一：type 设置时必须恰有一个字段有非空渲染内容并与 type 对应。

  边界: 只接收已归一化的 HTTPRouteFilter 对象 map；type 缺失、非枚举、字段互斥不满足、字段类型非法或子模板输出非法时中断。
  入参: HTTPRouteFilter 对象 map，包含必填 type 与八个配置字段中的一个。
  返回值: 不含父键的 HTTPRouteFilter YAML 字段片段。

  示例:
    {{- include "gateway-api.definitions.httpRouteFilter" (dict "type" "RequestRedirect" "requestRedirect" (dict "scheme" "https" "statusCode" 301)) }}
*/ -}}
{{- define "gateway-api.definitions.httpRouteFilter" -}}
  {{- $allowed := list "RequestHeaderModifier" "ResponseHeaderModifier" "RequestMirror" "RequestRedirect" "URLRewrite" "CORS" "ExternalAuth" "ExtensionRef" }}

  {{- /* type（HTTPRouteFilterType，必填）: 过滤器类型枚举，输入不区分大小写并归一化。 */ -}}
  {{- $typeRaw := include "base.get" (list . "type" (dict "required" true)) }}
  {{- $type := include "base.string.enum" (list (include "base.string.normalize" $typeRaw | trim) $allowed) }}
  {{- include "base.field" (list "type" $type "base.string" $allowed) }}

  {{- $presentCount := 0 }}
  {{- $presentKey := "" }}
  {{- $presentType := "" }}

  {{- /* requestHeaderModifier（HTTPHeaderFilter，可选）: 非空对象时委托 gateway-api.definitions.httpHeaderFilter 渲染。 */ -}}
  {{- $_requestHeaderModifierRaw := include "base.get" (list . "requestHeaderModifier") }}
  {{- if $_requestHeaderModifierRaw }}
    {{- $_parsed := $_requestHeaderModifierRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_parsed) "true" }}
      {{- fail "[gateway-api.definitions.httpRouteFilter] requestHeaderModifier: must be object type" }}
    {{- end }}
    {{- if $_parsed }}
      {{- $_renderedRaw := include "gateway-api.definitions.httpHeaderFilter" $_parsed }}
      {{- if ne (trim $_renderedRaw) "" }}
        {{- $_rendered := $_renderedRaw | fromYaml }}
        {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
          {{- fail "[gateway-api.definitions.httpRouteFilter] requestHeaderModifier: gateway-api.definitions.httpHeaderFilter returned invalid YAML" }}
        {{- end }}
        {{- if $_rendered }}
          {{- $presentCount = add1 $presentCount }}
          {{- $presentKey = "requestHeaderModifier" }}
          {{- $presentType = "RequestHeaderModifier" }}
          {{- include "base.field" (list "requestHeaderModifier" $_rendered "base.map") }}
        {{- end }}
      {{- end }}
    {{- end }}
  {{- end }}

  {{- /* responseHeaderModifier（HTTPHeaderFilter，可选）: 非空对象时委托 gateway-api.definitions.httpHeaderFilter 渲染。 */ -}}
  {{- $_responseHeaderModifierRaw := include "base.get" (list . "responseHeaderModifier") }}
  {{- if $_responseHeaderModifierRaw }}
    {{- $_parsed := $_responseHeaderModifierRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_parsed) "true" }}
      {{- fail "[gateway-api.definitions.httpRouteFilter] responseHeaderModifier: must be object type" }}
    {{- end }}
    {{- if $_parsed }}
      {{- $_renderedRaw := include "gateway-api.definitions.httpHeaderFilter" $_parsed }}
      {{- if ne (trim $_renderedRaw) "" }}
        {{- $_rendered := $_renderedRaw | fromYaml }}
        {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
          {{- fail "[gateway-api.definitions.httpRouteFilter] responseHeaderModifier: gateway-api.definitions.httpHeaderFilter returned invalid YAML" }}
        {{- end }}
        {{- if $_rendered }}
          {{- $presentCount = add1 $presentCount }}
          {{- $presentKey = "responseHeaderModifier" }}
          {{- $presentType = "ResponseHeaderModifier" }}
          {{- include "base.field" (list "responseHeaderModifier" $_rendered "base.map") }}
        {{- end }}
      {{- end }}
    {{- end }}
  {{- end }}

  {{- /* requestMirror（HTTPRequestMirrorFilter，可选）: 非空对象时委托 gateway-api.definitions.httpRequestMirrorFilter 渲染。 */ -}}
  {{- $_requestMirrorRaw := include "base.get" (list . "requestMirror") }}
  {{- if $_requestMirrorRaw }}
    {{- $_parsed := $_requestMirrorRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_parsed) "true" }}
      {{- fail "[gateway-api.definitions.httpRouteFilter] requestMirror: must be object type" }}
    {{- end }}
    {{- if $_parsed }}
      {{- $_renderedRaw := include "gateway-api.definitions.httpRequestMirrorFilter" $_parsed }}
      {{- if ne (trim $_renderedRaw) "" }}
        {{- $_rendered := $_renderedRaw | fromYaml }}
        {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
          {{- fail "[gateway-api.definitions.httpRouteFilter] requestMirror: gateway-api.definitions.httpRequestMirrorFilter returned invalid YAML" }}
        {{- end }}
        {{- if $_rendered }}
          {{- $presentCount = add1 $presentCount }}
          {{- $presentKey = "requestMirror" }}
          {{- $presentType = "RequestMirror" }}
          {{- include "base.field" (list "requestMirror" $_rendered "base.map") }}
        {{- end }}
      {{- end }}
    {{- end }}
  {{- end }}

  {{- /* requestRedirect（HTTPRequestRedirectFilter，可选）: 非空对象时委托 gateway-api.definitions.httpRequestRedirectFilter 渲染。 */ -}}
  {{- $_requestRedirectRaw := include "base.get" (list . "requestRedirect") }}
  {{- if $_requestRedirectRaw }}
    {{- $_parsed := $_requestRedirectRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_parsed) "true" }}
      {{- fail "[gateway-api.definitions.httpRouteFilter] requestRedirect: must be object type" }}
    {{- end }}
    {{- if $_parsed }}
      {{- $_renderedRaw := include "gateway-api.definitions.httpRequestRedirectFilter" $_parsed }}
      {{- if ne (trim $_renderedRaw) "" }}
        {{- $_rendered := $_renderedRaw | fromYaml }}
        {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
          {{- fail "[gateway-api.definitions.httpRouteFilter] requestRedirect: gateway-api.definitions.httpRequestRedirectFilter returned invalid YAML" }}
        {{- end }}
        {{- if $_rendered }}
          {{- $presentCount = add1 $presentCount }}
          {{- $presentKey = "requestRedirect" }}
          {{- $presentType = "RequestRedirect" }}
          {{- include "base.field" (list "requestRedirect" $_rendered "base.map") }}
        {{- end }}
      {{- end }}
    {{- end }}
  {{- end }}

  {{- /* urlRewrite（HTTPURLRewriteFilter，可选）: 非空对象时委托 gateway-api.definitions.httpURLRewriteFilter 渲染。 */ -}}
  {{- $_urlRewriteRaw := include "base.get" (list . "urlRewrite") }}
  {{- if $_urlRewriteRaw }}
    {{- $_parsed := $_urlRewriteRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_parsed) "true" }}
      {{- fail "[gateway-api.definitions.httpRouteFilter] urlRewrite: must be object type" }}
    {{- end }}
    {{- if $_parsed }}
      {{- $_renderedRaw := include "gateway-api.definitions.httpURLRewriteFilter" $_parsed }}
      {{- if ne (trim $_renderedRaw) "" }}
        {{- $_rendered := $_renderedRaw | fromYaml }}
        {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
          {{- fail "[gateway-api.definitions.httpRouteFilter] urlRewrite: gateway-api.definitions.httpURLRewriteFilter returned invalid YAML" }}
        {{- end }}
        {{- if $_rendered }}
          {{- $presentCount = add1 $presentCount }}
          {{- $presentKey = "urlRewrite" }}
          {{- $presentType = "URLRewrite" }}
          {{- include "base.field" (list "urlRewrite" $_rendered "base.map") }}
        {{- end }}
      {{- end }}
    {{- end }}
  {{- end }}

  {{- /* cors（HTTPCORSFilter，可选）: 非空对象时委托 gateway-api.definitions.httpCORSFilter 渲染。 */ -}}
  {{- $_corsRaw := include "base.get" (list . "cors") }}
  {{- if $_corsRaw }}
    {{- $_parsed := $_corsRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_parsed) "true" }}
      {{- fail "[gateway-api.definitions.httpRouteFilter] cors: must be object type" }}
    {{- end }}
    {{- if $_parsed }}
      {{- $_renderedRaw := include "gateway-api.definitions.httpCORSFilter" $_parsed }}
      {{- if ne (trim $_renderedRaw) "" }}
        {{- $_rendered := $_renderedRaw | fromYaml }}
        {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
          {{- fail "[gateway-api.definitions.httpRouteFilter] cors: gateway-api.definitions.httpCORSFilter returned invalid YAML" }}
        {{- end }}
        {{- if $_rendered }}
          {{- $presentCount = add1 $presentCount }}
          {{- $presentKey = "cors" }}
          {{- $presentType = "CORS" }}
          {{- include "base.field" (list "cors" $_rendered "base.map") }}
        {{- end }}
      {{- end }}
    {{- end }}
  {{- end }}

  {{- /* externalAuth（HTTPExternalAuthFilter，可选）: 非空对象时委托 gateway-api.definitions.httpExternalAuthFilter 渲染。 */ -}}
  {{- $_externalAuthRaw := include "base.get" (list . "externalAuth") }}
  {{- if $_externalAuthRaw }}
    {{- $_parsed := $_externalAuthRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_parsed) "true" }}
      {{- fail "[gateway-api.definitions.httpRouteFilter] externalAuth: must be object type" }}
    {{- end }}
    {{- if $_parsed }}
      {{- $_renderedRaw := include "gateway-api.definitions.httpExternalAuthFilter" $_parsed }}
      {{- if ne (trim $_renderedRaw) "" }}
        {{- $_rendered := $_renderedRaw | fromYaml }}
        {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
          {{- fail "[gateway-api.definitions.httpRouteFilter] externalAuth: gateway-api.definitions.httpExternalAuthFilter returned invalid YAML" }}
        {{- end }}
        {{- if $_rendered }}
          {{- $presentCount = add1 $presentCount }}
          {{- $presentKey = "externalAuth" }}
          {{- $presentType = "ExternalAuth" }}
          {{- include "base.field" (list "externalAuth" $_rendered "base.map") }}
        {{- end }}
      {{- end }}
    {{- end }}
  {{- end }}

  {{- /* extensionRef（LocalObjectReference，可选）: 非空对象时委托 gateway-api.definitions.localObjectReference 渲染。 */ -}}
  {{- $_extensionRefRaw := include "base.get" (list . "extensionRef") }}
  {{- if $_extensionRefRaw }}
    {{- $_parsed := $_extensionRefRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_parsed) "true" }}
      {{- fail "[gateway-api.definitions.httpRouteFilter] extensionRef: must be object type" }}
    {{- end }}
    {{- if $_parsed }}
      {{- $_renderedRaw := include "gateway-api.definitions.localObjectReference" $_parsed }}
      {{- if ne (trim $_renderedRaw) "" }}
        {{- $_rendered := $_renderedRaw | fromYaml }}
        {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
          {{- fail "[gateway-api.definitions.httpRouteFilter] extensionRef: gateway-api.definitions.localObjectReference returned invalid YAML" }}
        {{- end }}
        {{- if $_rendered }}
          {{- $presentCount = add1 $presentCount }}
          {{- $presentKey = "extensionRef" }}
          {{- $presentType = "ExtensionRef" }}
          {{- include "base.field" (list "extensionRef" $_rendered "base.map") }}
        {{- end }}
      {{- end }}
    {{- end }}
  {{- end }}

  {{- if ne $presentCount 1 }}
    {{- fail (printf "[gateway-api.definitions.httpRouteFilter] fields: exactly one of requestHeaderModifier, responseHeaderModifier, requestMirror, requestRedirect, urlRewrite, cors, externalAuth, extensionRef must have a value, got '%d'" $presentCount) }}
  {{- end }}
  {{- if ne $presentType $type }}
    {{- fail (printf "[gateway-api.definitions.httpRouteFilter] type: %s does not match field %s" $type $presentKey) }}
  {{- end }}
{{- end }}


{{- /*
  把 HTTPRouteFilter 字符串简写归一化为对象 map。

  行为:
    - 使用 GATEWAY.HTTP_ROUTE.FILTER_ARROW 捕获 type 与 -> 后的配置原文，type 不区分大小写并归一化为官方值。
    - CORS 与 ExternalAuth 不支持字符串简写，命中时显式中断。
    - RequestHeaderModifier 与 ResponseHeaderModifier 使用 GATEWAY.GRPC_ROUTE.FILTER_ACTION 拆分动作与括号内条目，委托 gateway-api.definitions.httpHeaderFilter.normalize。
    - RequestMirror 委托 gateway-api.definitions.httpRequestMirrorFilter.normalize。
    - RequestRedirect 委托 gateway-api.definitions.httpRequestRedirectFilter.normalize。
    - URLRewrite 委托 gateway-api.definitions.httpURLRewriteFilter.normalize。
    - ExtensionRef 委托 gateway-api.definitions.localObjectReference.normalize。
    - 不校验配置内部字段，由 gateway-api.definitions.httpRouteFilter 负责。

  边界: type、箭头、不支持简写的类型、动作或子简写格式非法时中断。

  入参: dict，包含字段路径 key 与字符串简写 value。
  返回值: HTTPRouteFilter 对象 map 的 YAML 字符串。

  示例:
    {{- include "gateway-api.definitions.httpRouteFilter.normalize" (dict "key" "filters[0]" "value" "RequestRedirect -> https:example.com#301") }}
*/ -}}
{{- define "gateway-api.definitions.httpRouteFilter.normalize" -}}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $key := .key }}
  {{- $value := trim .value }}
  {{- $arrow := $const.GATEWAY.HTTP_ROUTE.FILTER_ARROW }}
  {{- if not (mustRegexMatch $arrow $value) }}
    {{- fail (printf "[gateway-api.definitions.httpRouteFilter] %s: invalid HTTPRouteFilter %q. Expected <type> -> ..." $key $value) }}
  {{- end }}
  {{- $_typeRaw := mustRegexReplaceAll $arrow $value "$1" | trim }}
  {{- $_rest := mustRegexReplaceAll $arrow $value "$2" | trim }}
  {{- $allowed := list "RequestHeaderModifier" "ResponseHeaderModifier" "RequestMirror" "RequestRedirect" "URLRewrite" "CORS" "ExternalAuth" "ExtensionRef" }}
  {{- $type := include "base.string.enum" (list $_typeRaw $allowed) }}
  {{- if or (eq $type "CORS") (eq $type "ExternalAuth") }}
    {{- fail (printf "[gateway-api.definitions.httpRouteFilter] %s: filter type %s does not support string shorthand" $key $type) }}
  {{- end }}
  {{- if not $_rest }}
    {{- fail (printf "[gateway-api.definitions.httpRouteFilter] %s: %s shorthand must include a configuration" $key $type) }}
  {{- end }}
  {{- $filter := dict "type" $type }}

  {{- if or (eq $type "RequestHeaderModifier") (eq $type "ResponseHeaderModifier") }}
    {{- $_actionPattern := $const.GATEWAY.GRPC_ROUTE.FILTER_ACTION }}
    {{- if not (mustRegexMatch $_actionPattern $_rest) }}
      {{- fail (printf "[gateway-api.definitions.httpRouteFilter] %s: invalid %s configuration %q. Expected set|add|remove (<name=value>|[name] ...)" $key $type $_rest) }}
    {{- end }}
    {{- $_actionRaw := mustRegexReplaceAll $_actionPattern $_rest "$1" | trim }}
    {{- $_entries := mustRegexReplaceAll $_actionPattern $_rest "$2" }}
    {{- $_fieldKey := ternary "responseHeaderModifier" "requestHeaderModifier" (eq $type "ResponseHeaderModifier") }}
    {{- $_headerFilter := include "gateway-api.definitions.httpHeaderFilter.normalize" (dict "key" (printf "%s.%s" $key $_fieldKey) "action" $_actionRaw "value" $_entries) | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_headerFilter) "true" }}
      {{- fail (printf "[gateway-api.definitions.httpRouteFilter] %s: gateway-api.definitions.httpHeaderFilter.normalize returned invalid YAML" $key) }}
    {{- end }}
    {{- $_ := set $filter $_fieldKey $_headerFilter }}

  {{- else if eq $type "RequestMirror" }}
    {{- $_mirror := include "gateway-api.definitions.httpRequestMirrorFilter.normalize" (dict "key" (printf "%s.requestMirror" $key) "value" $_rest) | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_mirror) "true" }}
      {{- fail (printf "[gateway-api.definitions.httpRouteFilter] %s: gateway-api.definitions.httpRequestMirrorFilter.normalize returned invalid YAML" $key) }}
    {{- end }}
    {{- $_ := set $filter "requestMirror" $_mirror }}

  {{- else if eq $type "RequestRedirect" }}
    {{- $_redirect := include "gateway-api.definitions.httpRequestRedirectFilter.normalize" (dict "key" (printf "%s.requestRedirect" $key) "value" $_rest) | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_redirect) "true" }}
      {{- fail (printf "[gateway-api.definitions.httpRouteFilter] %s: gateway-api.definitions.httpRequestRedirectFilter.normalize returned invalid YAML" $key) }}
    {{- end }}
    {{- $_ := set $filter "requestRedirect" $_redirect }}

  {{- else if eq $type "URLRewrite" }}
    {{- $_rewrite := include "gateway-api.definitions.httpURLRewriteFilter.normalize" (dict "key" (printf "%s.urlRewrite" $key) "value" $_rest) | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rewrite) "true" }}
      {{- fail (printf "[gateway-api.definitions.httpRouteFilter] %s: gateway-api.definitions.httpURLRewriteFilter.normalize returned invalid YAML" $key) }}
    {{- end }}
    {{- $_ := set $filter "urlRewrite" $_rewrite }}

  {{- else }}
    {{- $_extension := include "gateway-api.definitions.localObjectReference.normalize" (dict "key" (printf "%s.extensionRef" $key) "value" $_rest) | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_extension) "true" }}
      {{- fail (printf "[gateway-api.definitions.httpRouteFilter] %s: gateway-api.definitions.localObjectReference.normalize returned invalid YAML" $key) }}
    {{- end }}
    {{- $_ := set $filter "extensionRef" $_extension }}
  {{- end }}

  {{- toYaml $filter }}
{{- end }}
