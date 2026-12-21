{{- /*
  渲染 gateway.networking.k8s.io/v1 的 GatewaySpec 字段片段。

  行为 (按 API 字段顺序):
    - gatewayClassName (ObjectName，必填): 1～253 字符，保留原拼写。
    - listeners (Listener array，必填): 只接受原生对象数组，拒绝字符串简写、空对象与 null；每项委托 gateway-api.definitions.listener，1～64 项并保持输入顺序；listeners[].name 在 Gateway 内须唯一。
    - addresses (GatewaySpecAddress array，可选): 只接受原生对象数组，拒绝字符串简写与 null；每项委托 gateway-api.definitions.gatewaySpecAddress，最多 16 项并保持输入顺序；空结果省略。
    - infrastructure (GatewayInfrastructure，可选): 原生对象，委托 gateway-api.definitions.gatewayInfrastructure；空对象或 null 时省略。
    - allowedListeners (AllowedListeners，可选): 原生对象，委托 gateway-api.definitions.allowedListeners；空对象或 null 时省略。
    - tls (GatewayTLSConfig，可选): 原生对象，委托 gateway-api.definitions.gatewayTLSConfig；空对象或 null 时省略。
    - defaultScope (GatewayDefaultScope，可选): 只接受 All 与 None，输入不区分大小写并归一化为官方值；缺失时省略，空字符串、非法值或无效类型中断。

  边界: 只接收 GatewaySpec 字段直接位于 `.` 的上下文 map；字段类型、必填、数量、唯一性、枚举、数组元素或子模板输出非法时中断。
  入参: GatewaySpec 字段直接位于 `.` 的上下文 map，与 ObjectMeta 字段同层；可包含 gatewayClassName、listeners、addresses、infrastructure、allowedListeners、tls 与 defaultScope。
  返回值: GatewaySpec YAML 字段片段；全部可选字段未产生输出时返回空内容（gatewayClassName 与 listeners 必填）。

  示例:
    {{- include "gateway-api.infrastructure.gatewaySpec" (dict "gatewayClassName" "edge" "listeners" (list (dict "name" "web" "port" 80 "protocol" "HTTP"))) }}
*/ -}}
{{- define "gateway-api.infrastructure.gatewaySpec" -}}
  {{- /* gatewayClassName（ObjectName，必填）: 1～253 字符。 */ -}}
  {{- $gatewayClassName := include "base.string.normalize" (include "base.get" (list . "gatewayClassName" (dict "required" true))) | trim }}
  {{- if or (not $gatewayClassName) (gt (len (splitList "" $gatewayClassName)) 253) }}
    {{- fail "[gateway-api.infrastructure.gatewaySpec] gatewayClassName: expected 1 to 253 characters" }}
  {{- end }}

  {{- /* listeners（Listener array，必填）: 原生对象数组，1～64 项，名称唯一并保持顺序。 */ -}}
  {{- $_listenersParsed := include "base.get" (list . "listeners" (dict "required" true)) | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_listenersParsed) "true" }}
    {{- fail "[gateway-api.infrastructure.gatewaySpec] listeners: must be array type" }}
  {{- end }}
  {{- $listeners := list }}
  {{- $seenListenerNames := dict }}
  {{- range $_i, $_item := $_listenersParsed }}
    {{- if kindIs "string" $_item }}
      {{- fail (printf "[gateway-api.infrastructure.gatewaySpec] listeners[%d]: expected object type, got 'string'" $_i) }}

    {{- else if kindIs "map" $_item }}
      {{- if not $_item }}
        {{- fail (printf "[gateway-api.infrastructure.gatewaySpec] listeners[%d]: object must not be empty" $_i) }}
      {{- end }}

    {{- else if kindIs "invalid" $_item }}
      {{- fail (printf "[gateway-api.infrastructure.gatewaySpec] listeners[%d]: expected object type, got 'null'" $_i) }}

    {{- else }}
      {{- fail (printf "[gateway-api.infrastructure.gatewaySpec] listeners[%d]: expected object type, got '%s'" $_i (kindOf $_item)) }}
    {{- end }}

    {{- $_rendered := include "gateway-api.definitions.listener" $_item | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail (printf "[gateway-api.infrastructure.gatewaySpec] listeners[%d]: gateway-api.definitions.listener returned invalid YAML" $_i) }}
    {{- end }}
    {{- if empty $_rendered }}
      {{- fail (printf "[gateway-api.infrastructure.gatewaySpec] listeners[%d]: gateway-api.definitions.listener returned empty output" $_i) }}
    {{- end }}
    {{- $_listenerName := lower (toString (get $_rendered "name")) }}
    {{- if hasKey $seenListenerNames $_listenerName }}
      {{- fail (printf "[gateway-api.infrastructure.gatewaySpec] listeners[%d].name: duplicate listener name '%s'" $_i $_listenerName) }}
    {{- end }}
    {{- $_ := set $seenListenerNames $_listenerName true }}
    {{- $listeners = mustAppend $listeners $_rendered }}
  {{- end }}
  {{- if or (lt (len $listeners) 1) (gt (len $listeners) 64) }}
    {{- fail "[gateway-api.infrastructure.gatewaySpec] listeners: expected 1 to 64 entries" }}
  {{- end }}

  {{- /* addresses（GatewaySpecAddress array，可选）: 原生对象数组，最多 16 项并保持顺序；空对象项保留为 `{}`。 */ -}}
  {{- $addresses := list }}
  {{- $_addressesRaw := include "base.get" (list . "addresses" (dict "allowEmpty" false)) }}
  {{- if $_addressesRaw }}
    {{- $_addressesParsed := $_addressesRaw | fromYamlArray }}
    {{- if eq (include "base.isFromYamlArrayError" $_addressesParsed) "true" }}
      {{- fail "[gateway-api.infrastructure.gatewaySpec] addresses: must be array type" }}
    {{- end }}
    {{- range $_i, $_item := $_addressesParsed }}
      {{- if kindIs "string" $_item }}
        {{- fail (printf "[gateway-api.infrastructure.gatewaySpec] addresses[%d]: expected object type, got 'string'" $_i) }}
      {{- else if kindIs "map" $_item }}
        {{- /* 空对象是合法的 GatewaySpecAddress，保留为 `{}`。 */ -}}
      {{- else if kindIs "invalid" $_item }}
        {{- fail (printf "[gateway-api.infrastructure.gatewaySpec] addresses[%d]: expected object type, got 'null'" $_i) }}
      {{- else }}
        {{- fail (printf "[gateway-api.infrastructure.gatewaySpec] addresses[%d]: expected object type, got '%s'" $_i (kindOf $_item)) }}
      {{- end }}
      {{- $_rendered := include "gateway-api.definitions.gatewaySpecAddress" $_item | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
        {{- fail (printf "[gateway-api.infrastructure.gatewaySpec] addresses[%d]: gateway-api.definitions.gatewaySpecAddress returned invalid YAML" $_i) }}
      {{- end }}
      {{- if empty $_rendered }}
        {{- $addresses = mustAppend $addresses (dict) }}
      {{- else }}
        {{- $addresses = mustAppend $addresses $_rendered }}
      {{- end }}
    {{- end }}
    {{- if gt (len $addresses) 16 }}
      {{- fail "[gateway-api.infrastructure.gatewaySpec] addresses: expected at most 16 entries" }}
    {{- end }}
  {{- end }}

  {{- /* infrastructure（GatewayInfrastructure，可选）: 原生对象，空对象或 null 省略。 */ -}}
  {{- $infrastructureOutput := dict }}
  {{- $_infrastructureRaw := include "base.get" (list . "infrastructure" (dict "allowEmpty" false)) }}
  {{- if $_infrastructureRaw }}
    {{- $_infrastructureParsed := $_infrastructureRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_infrastructureParsed) "true" }}
      {{- fail "[gateway-api.infrastructure.gatewaySpec] infrastructure: must be object type" }}
    {{- end }}
    {{- if not (kindIs "map" $_infrastructureParsed) }}
      {{- fail "[gateway-api.infrastructure.gatewaySpec] infrastructure: must be object type" }}
    {{- end }}
    {{- if $_infrastructureParsed }}
      {{- $_infrastructureRendered := include "gateway-api.definitions.gatewayInfrastructure" $_infrastructureParsed | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_infrastructureRendered) "true" }}
        {{- fail "[gateway-api.infrastructure.gatewaySpec] infrastructure: gateway-api.definitions.gatewayInfrastructure returned invalid YAML" }}
      {{- end }}
      {{- if $_infrastructureRendered }}
        {{- $infrastructureOutput = $_infrastructureRendered }}
      {{- end }}
    {{- end }}
  {{- end }}

  {{- /* allowedListeners（AllowedListeners，可选）: 原生对象，空对象或 null 省略。 */ -}}
  {{- $allowedListenersOutput := dict }}
  {{- $_allowedListenersRaw := include "base.get" (list . "allowedListeners" (dict "allowEmpty" false)) }}
  {{- if $_allowedListenersRaw }}
    {{- $_allowedListenersParsed := $_allowedListenersRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_allowedListenersParsed) "true" }}
      {{- fail "[gateway-api.infrastructure.gatewaySpec] allowedListeners: must be object type" }}
    {{- end }}
    {{- if not (kindIs "map" $_allowedListenersParsed) }}
      {{- fail "[gateway-api.infrastructure.gatewaySpec] allowedListeners: must be object type" }}
    {{- end }}
    {{- if $_allowedListenersParsed }}
      {{- $_allowedListenersRendered := include "gateway-api.definitions.allowedListeners" $_allowedListenersParsed | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_allowedListenersRendered) "true" }}
        {{- fail "[gateway-api.infrastructure.gatewaySpec] allowedListeners: gateway-api.definitions.allowedListeners returned invalid YAML" }}
      {{- end }}
      {{- if $_allowedListenersRendered }}
        {{- $allowedListenersOutput = $_allowedListenersRendered }}
      {{- end }}
    {{- end }}
  {{- end }}

  {{- /* tls（GatewayTLSConfig，可选）: 原生对象，空对象或 null 省略。 */ -}}
  {{- $tlsOutput := dict }}
  {{- $_tlsRaw := include "base.get" (list . "tls" (dict "allowEmpty" false)) }}
  {{- if $_tlsRaw }}
    {{- $_tlsParsed := $_tlsRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_tlsParsed) "true" }}
      {{- fail "[gateway-api.infrastructure.gatewaySpec] tls: must be object type" }}
    {{- end }}
    {{- if not (kindIs "map" $_tlsParsed) }}
      {{- fail "[gateway-api.infrastructure.gatewaySpec] tls: must be object type" }}
    {{- end }}
    {{- if $_tlsParsed }}
      {{- $_tlsRendered := include "gateway-api.definitions.gatewayTLSConfig" $_tlsParsed | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_tlsRendered) "true" }}
        {{- fail "[gateway-api.infrastructure.gatewaySpec] tls: gateway-api.definitions.gatewayTLSConfig returned invalid YAML" }}
      {{- end }}
      {{- if $_tlsRendered }}
        {{- $tlsOutput = $_tlsRendered }}
      {{- end }}
    {{- end }}
  {{- end }}

  {{- /* defaultScope（GatewayDefaultScope，可选）: 只接受 All 与 None，大小写不敏感归一化；缺失省略，空字符串或非法值中断。 */ -}}
  {{- $defaultScope := "" }}
  {{- $_defaultScopeRaw := include "base.get" (list . "defaultScope" (dict "allowEmpty" false)) }}
  {{- if $_defaultScopeRaw }}
    {{- $allowedScopes := list "All" "None" }}
    {{- $defaultScope = include "base.string.enum" (list (include "base.string.normalize" $_defaultScopeRaw | trim) $allowedScopes) }}
  {{- end }}

  {{- include "base.field" (list "gatewayClassName" (quote $gatewayClassName) "base.rawString") }}
  {{- include "base.field" (list "listeners" $listeners "base.slice") }}
  {{- if $addresses }}
    {{- include "base.field" (list "addresses" $addresses "base.slice") }}
  {{- end }}
  {{- if $infrastructureOutput }}
    {{- include "base.field" (list "infrastructure" $infrastructureOutput "base.map") }}
  {{- end }}
  {{- if $allowedListenersOutput }}
    {{- include "base.field" (list "allowedListeners" $allowedListenersOutput "base.map") }}
  {{- end }}
  {{- if $tlsOutput }}
    {{- include "base.field" (list "tls" $tlsOutput "base.map") }}
  {{- end }}
  {{- if $defaultScope }}
    {{- include "base.field" (list "defaultScope" $defaultScope "base.string" (list "All" "None")) }}
  {{- end }}
{{- end }}
