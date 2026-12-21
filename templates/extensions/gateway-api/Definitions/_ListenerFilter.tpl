{{- /*
  渲染 gateway.networking.k8s.io/v1 的单个 ListenerFilter。

  行为 (按 API 字段顺序):
    - type (ListenerFilterType，必填): 只接受 ExternalAuth 与 ExtensionRef，输入不区分大小写并归一化为官方值。
    - externalAuth (HTTPExternalAuthFilter，可选): 与 extensionRef 互斥且唯一；只接受原生对象，字段不接受字符串简写；type 为 ExternalAuth 时必须提供并委托 gateway-api.definitions.httpExternalAuthFilter 渲染。
    - extensionRef (LocalObjectReference，可选): 只接受原生对象；type 为 ExtensionRef 时必须提供并委托 gateway-api.definitions.localObjectReference 渲染。

  边界: 只接收 ListenerFilter 对象 map；type 非法、externalAuth 与 extensionRef 同时存在、type 对应字段缺失、原生对象类型非法、externalAuth 子字段为字符串简写或子模板输出非法时中断。
  入参: ListenerFilter 对象 map，包含必填 type 与对应必填的 externalAuth 或 extensionRef。
  返回值: 不含父键的 ListenerFilter YAML 字段片段。

  示例:
    {{- include "gateway-api.definitions.listenerFilter" (dict "type" "ExtensionRef" "extensionRef" (dict "group" "example.com" "kind" "AuthPlugin" "name" "jwt")) }}
*/ -}}
{{- define "gateway-api.definitions.listenerFilter" -}}
  {{- $allowedTypes := list "ExternalAuth" "ExtensionRef" }}

  {{- /* type（ListenerFilterType，必填）: 过滤类型枚举，输入不区分大小写并归一化。 */ -}}
  {{- $typeRaw := include "base.get" (list . "type" (dict "required" true)) }}
  {{- $type := include "base.string.enum" (list (include "base.string.normalize" $typeRaw | trim) $allowedTypes) }}

  {{- /* externalAuth（HTTPExternalAuthFilter，可选）: 原生对象，与 type 对应时委托 gateway-api.definitions.httpExternalAuthFilter。 */ -}}
  {{- $_externalAuthPresent := or (and (hasKey . "externalAuth") (ne (kindOf (get . "externalAuth")) "invalid")) (and (hasKey . "externalAuthAlias") (ne (kindOf (get . "externalAuthAlias")) "invalid")) }}
  {{- $_externalAuthRaw := include "base.get" (list . "externalAuth") }}
  {{- $externalAuth := dict }}
  {{- if $_externalAuthPresent }}
    {{- if ne (trim $_externalAuthRaw) "" }}
      {{- $_externalAuthParsed := $_externalAuthRaw | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_externalAuthParsed) "true" }}
        {{- fail "[gateway-api.definitions.listenerFilter] externalAuth: must be object type" }}
      {{- end }}
      {{- if not (kindIs "map" $_externalAuthParsed) }}
        {{- fail "[gateway-api.definitions.listenerFilter] externalAuth: must be object type" }}
      {{- end }}
      {{- $externalAuth = $_externalAuthParsed }}
    {{- else }}
      {{- $_externalAuthIsMap := or (and (hasKey . "externalAuth") (kindIs "map" (get . "externalAuth"))) (and (hasKey . "externalAuthAlias") (kindIs "map" (get . "externalAuthAlias"))) }}
      {{- if not $_externalAuthIsMap }}
        {{- fail "[gateway-api.definitions.listenerFilter] externalAuth: must be object type" }}
      {{- end }}
      {{- $externalAuth = dict }}
    {{- end }}
  {{- end }}

  {{- /* extensionRef（LocalObjectReference，可选）: 原生对象，与 type 对应时委托 gateway-api.definitions.localObjectReference。 */ -}}
  {{- $_extensionRefPresent := or (and (hasKey . "extensionRef") (ne (kindOf (get . "extensionRef")) "invalid")) (and (hasKey . "extensionRefAlias") (ne (kindOf (get . "extensionRefAlias")) "invalid")) }}
  {{- $_extensionRefRaw := include "base.get" (list . "extensionRef") }}
  {{- $extensionRef := dict }}
  {{- if $_extensionRefPresent }}
    {{- if ne (trim $_extensionRefRaw) "" }}
      {{- $_extensionRefParsed := $_extensionRefRaw | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_extensionRefParsed) "true" }}
        {{- fail "[gateway-api.definitions.listenerFilter] extensionRef: must be object type" }}
      {{- end }}
      {{- if not (kindIs "map" $_extensionRefParsed) }}
        {{- fail "[gateway-api.definitions.listenerFilter] extensionRef: must be object type" }}
      {{- end }}
      {{- $extensionRef = $_extensionRefParsed }}
    {{- else }}
      {{- $_extensionRefIsMap := or (and (hasKey . "extensionRef") (kindIs "map" (get . "extensionRef"))) (and (hasKey . "extensionRefAlias") (kindIs "map" (get . "extensionRefAlias"))) }}
      {{- if not $_extensionRefIsMap }}
        {{- fail "[gateway-api.definitions.listenerFilter] extensionRef: must be object type" }}
      {{- end }}
      {{- $extensionRef = dict }}
    {{- end }}
  {{- end }}

  {{- if and $_externalAuthPresent $_extensionRefPresent }}
    {{- fail "[gateway-api.definitions.listenerFilter] externalAuth: mutually exclusive with extensionRef" }}
  {{- end }}

  {{- $externalAuthRendered := dict }}
  {{- $extensionRefRendered := dict }}
  {{- if eq $type "ExternalAuth" }}
    {{- if not $_externalAuthPresent }}
      {{- fail "[gateway-api.definitions.listenerFilter] externalAuth: required when type is ExternalAuth" }}
    {{- end }}
    {{- range $_field := list "backendRef" "grpc" "http" "forwardBody" }}
      {{- range $_key := list $_field (printf "%sAlias" $_field) }}
        {{- if and (hasKey $externalAuth $_key) (ne (kindOf (get $externalAuth $_key)) "invalid") }}
          {{- if not (kindIs "map" (get $externalAuth $_key)) }}
            {{- fail (printf "[gateway-api.definitions.listenerFilter] externalAuth.%s: must be object type" $_field) }}
          {{- end }}
        {{- end }}
      {{- end }}
    {{- end }}
    {{- $_externalAuthOutput := include "gateway-api.definitions.httpExternalAuthFilter" $externalAuth | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_externalAuthOutput) "true" }}
      {{- fail "[gateway-api.definitions.listenerFilter] externalAuth: gateway-api.definitions.httpExternalAuthFilter returned invalid YAML" }}
    {{- end }}
    {{- if empty $_externalAuthOutput }}
      {{- fail "[gateway-api.definitions.listenerFilter] externalAuth: gateway-api.definitions.httpExternalAuthFilter returned empty output" }}
    {{- end }}
    {{- $externalAuthRendered = $_externalAuthOutput }}

  {{- else }}
    {{- if not $_extensionRefPresent }}
      {{- fail "[gateway-api.definitions.listenerFilter] extensionRef: required when type is ExtensionRef" }}
    {{- end }}
    {{- $_extensionRefOutput := include "gateway-api.definitions.localObjectReference" $extensionRef | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_extensionRefOutput) "true" }}
      {{- fail "[gateway-api.definitions.listenerFilter] extensionRef: gateway-api.definitions.localObjectReference returned invalid YAML" }}
    {{- end }}
    {{- if empty $_extensionRefOutput }}
      {{- fail "[gateway-api.definitions.listenerFilter] extensionRef: gateway-api.definitions.localObjectReference returned empty output" }}
    {{- end }}
    {{- $extensionRefRendered = $_extensionRefOutput }}
  {{- end }}

  {{- include "base.field" (list "type" $type "base.string" $allowedTypes) }}
  {{- if $externalAuthRendered }}
    {{- include "base.field" (list "externalAuth" $externalAuthRendered "base.map") }}
  {{- end }}
  {{- if $extensionRefRendered }}
    {{- include "base.field" (list "extensionRef" $extensionRefRendered "base.map") }}
  {{- end }}
{{- end }}
