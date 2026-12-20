{{- /*
  渲染 gateway.networking.k8s.io/v1 的 GRPCRouteFilter 字段片段。

  行为 (按 API 字段顺序):
    - type (GRPCRouteFilterType，必填): 只接受 RequestHeaderModifier、ResponseHeaderModifier、RequestMirror 与 ExtensionRef，输入不区分大小写并归一化为官方值。
    - requestHeaderModifier (HTTPHeaderFilter，可选): 委托 gateway-api.definitions.httpHeaderFilter 渲染。
    - responseHeaderModifier (HTTPHeaderFilter，可选): 委托 gateway-api.definitions.httpHeaderFilter 渲染。
    - requestMirror (HTTPRequestMirrorFilter，可选): 委托 gateway-api.definitions.httpRequestMirrorFilter 渲染。
    - extensionRef (LocalObjectReference，可选): 委托 gateway-api.definitions.localObjectReference 渲染。
    - 四个配置字段互斥唯一：type 设置时必须恰有一个字段有非空值，且字段必须与 type 对应。

  边界: 只接收已归一化的 GRPCRouteFilter 对象 map；type 缺失、非枚举、字段互斥不满足、字段类型非法或子模板输出非法时中断。
  入参: GRPCRouteFilter 对象 map，包含必填 type 与四个配置字段中的一个。
  返回值: 不含父键的 GRPCRouteFilter YAML 字段片段。

  示例:
    {{- include "gateway-api.definitions.grpcRouteFilter" (dict "type" "RequestMirror" "requestMirror" (dict "backendRef" (dict "name" "mirror" "port" 443))) }}
*/ -}}
{{- define "gateway-api.definitions.grpcRouteFilter" -}}
  {{- $allowed := list "RequestHeaderModifier" "ResponseHeaderModifier" "RequestMirror" "ExtensionRef" }}
  {{- $filter := . }}

  {{- /* type（GRPCRouteFilterType，必填）: 过滤器类型枚举，输入不区分大小写并归一化。 */ -}}
  {{- $typeRaw := include "base.get" (list $filter "type" (dict "required" true)) }}
  {{- $typeValue := include "base.string.normalize" $typeRaw | trim }}
  {{- $type := include "base.string.enum" (list $typeValue $allowed) }}

  {{- /* 四个配置字段（互斥唯一）: 按官方字段顺序逐个判断非空 map 并渲染，统计有值字段。 */ -}}
  {{- $fieldDefines := list
        (dict "key" "requestHeaderModifier" "type" "RequestHeaderModifier" "define" "gateway-api.definitions.httpHeaderFilter")
        (dict "key" "responseHeaderModifier" "type" "ResponseHeaderModifier" "define" "gateway-api.definitions.httpHeaderFilter")
        (dict "key" "requestMirror" "type" "RequestMirror" "define" "gateway-api.definitions.httpRequestMirrorFilter")
        (dict "key" "extensionRef" "type" "ExtensionRef" "define" "gateway-api.definitions.localObjectReference") }}
  {{- $present := list }}
  {{- range $_field := $fieldDefines }}
    {{- $_key := index $_field "key" }}
    {{- $_raw := include "base.get" (list $filter $_key) }}
    {{- if $_raw }}
      {{- $_parsed := $_raw | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_parsed) "true" }}
        {{- fail (printf "[gateway-api.definitions.grpcRouteFilter] %s: must be object type" $_key) }}
      {{- end }}
      {{- if not (kindIs "map" $_parsed) }}
        {{- fail (printf "[gateway-api.definitions.grpcRouteFilter] %s: must be object type" $_key) }}
      {{- end }}
      {{- if $_parsed }}
        {{- $_define := index $_field "define" }}
        {{- $_renderedRaw := include $_define $_parsed }}
        {{- if ne (trim $_renderedRaw) "" }}
          {{- $_rendered := $_renderedRaw | fromYaml }}
          {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
            {{- fail (printf "[gateway-api.definitions.grpcRouteFilter] %s: %s returned invalid YAML" $_key $_define) }}
          {{- end }}
          {{- if $_rendered }}
            {{- $present = mustAppend $present (dict "key" $_key "type" (index $_field "type") "value" $_rendered) }}
          {{- end }}
        {{- end }}
      {{- end }}
    {{- end }}
  {{- end }}
  {{- if ne (len $present) 1 }}
    {{- fail (printf "[gateway-api.definitions.grpcRouteFilter] fields: exactly one of requestHeaderModifier, responseHeaderModifier, requestMirror, extensionRef must have a value, got '%d'" (len $present)) }}
  {{- end }}
  {{- $_selected := index $present 0 }}
  {{- if ne $_selected.type $type }}
    {{- fail (printf "[gateway-api.definitions.grpcRouteFilter] type: %s does not match field %s" $type $_selected.key) }}
  {{- end }}

  {{- include "base.field" (list "type" $type "base.string" $allowed) }}
  {{- include "base.field" (list $_selected.key $_selected.value "base.map") }}
{{- end }}


{{- /*
  把 GRPCRouteFilter 字符串简写归一化为对象 map。

  行为:
    - 使用 GATEWAY.GRPC_ROUTE.FILTER_ARROW 捕获 type 与 -> 后的配置原文，type 不区分大小写并归一化为官方值。
    - RequestHeaderModifier 与 ResponseHeaderModifier 使用 GATEWAY.GRPC_ROUTE.FILTER_ACTION 拆分动作与括号内条目，委托 gateway-api.definitions.httpHeaderFilter.normalize。
    - RequestMirror 委托 gateway-api.definitions.httpRequestMirrorFilter.normalize。
    - ExtensionRef 委托 gateway-api.definitions.localObjectReference.normalize。
    - 不校验配置内部字段，由 gateway-api.definitions.grpcRouteFilter 负责。

  边界: type、箭头、动作或子简写格式非法时中断。

  入参: dict，包含字段路径 key 与字符串简写 value。
  返回值: GRPCRouteFilter 对象 map 的 YAML 字符串。

  示例:
    {{- include "gateway-api.definitions.grpcRouteFilter.normalize" (dict "key" "filters[0]" "value" "RequestHeaderModifier -> set (X-Foo=bar)") }}
*/ -}}
{{- define "gateway-api.definitions.grpcRouteFilter.normalize" -}}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $key := .key }}
  {{- $value := trim .value }}
  {{- $arrow := $const.GATEWAY.GRPC_ROUTE.FILTER_ARROW }}
  {{- if not (mustRegexMatch $arrow $value) }}
    {{- fail (printf "[gateway-api.definitions.grpcRouteFilter] %s: invalid GRPCRouteFilter %q. Expected <type> -> ..." $key $value) }}
  {{- end }}
  {{- $_typeRaw := mustRegexReplaceAll $arrow $value "$1" | trim }}
  {{- $_rest := mustRegexReplaceAll $arrow $value "$2" | trim }}
  {{- $allowed := list "RequestHeaderModifier" "ResponseHeaderModifier" "RequestMirror" "ExtensionRef" }}
  {{- $type := include "base.string.enum" (list $_typeRaw $allowed) }}
  {{- $filter := dict "type" $type }}

  {{- if or (eq $type "RequestHeaderModifier") (eq $type "ResponseHeaderModifier") }}
    {{- $_actionPattern := $const.GATEWAY.GRPC_ROUTE.FILTER_ACTION }}
    {{- if not (mustRegexMatch $_actionPattern $_rest) }}
      {{- fail (printf "[gateway-api.definitions.grpcRouteFilter] %s: invalid %s configuration %q. Expected set|add|remove (<name=value>|<header> ...)" $key $type $_rest) }}
    {{- end }}
    {{- $_actionRaw := mustRegexReplaceAll $_actionPattern $_rest "$1" | trim }}
    {{- $_entries := mustRegexReplaceAll $_actionPattern $_rest "$2" }}
    {{- $_fieldKey := ternary "responseHeaderModifier" "requestHeaderModifier" (eq $type "ResponseHeaderModifier") }}
    {{- $_headerFilter := include "gateway-api.definitions.httpHeaderFilter.normalize" (dict "key" (printf "%s.%s" $key $_fieldKey) "action" $_actionRaw "value" $_entries) | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_headerFilter) "true" }}
      {{- fail (printf "[gateway-api.definitions.grpcRouteFilter] %s: gateway-api.definitions.httpHeaderFilter.normalize returned invalid YAML" $key) }}
    {{- end }}
    {{- $_ := set $filter $_fieldKey $_headerFilter }}

  {{- else if eq $type "RequestMirror" }}
    {{- $_mirror := include "gateway-api.definitions.httpRequestMirrorFilter.normalize" (dict "key" (printf "%s.requestMirror" $key) "value" $_rest) | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_mirror) "true" }}
      {{- fail (printf "[gateway-api.definitions.grpcRouteFilter] %s: gateway-api.definitions.httpRequestMirrorFilter.normalize returned invalid YAML" $key) }}
    {{- end }}
    {{- $_ := set $filter "requestMirror" $_mirror }}

  {{- else }}
    {{- $_extension := include "gateway-api.definitions.localObjectReference.normalize" (dict "key" (printf "%s.extensionRef" $key) "value" $_rest) | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_extension) "true" }}
      {{- fail (printf "[gateway-api.definitions.grpcRouteFilter] %s: gateway-api.definitions.localObjectReference.normalize returned invalid YAML" $key) }}
    {{- end }}
    {{- $_ := set $filter "extensionRef" $_extension }}
  {{- end }}

  {{- toYaml $filter }}
{{- end }}
