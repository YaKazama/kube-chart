{{- /*
  渲染 gateway.networking.k8s.io/v1 的 GatewayTLSConfig 字段片段。

  行为 (按 API 字段顺序):
    - backend (GatewayBackendTLS，可选): 原生 GatewayBackendTLS 对象，委托 gateway-api.definitions.gatewayBackendTLS 渲染；空对象或 null 时省略。
    - frontend (FrontendTLSConfig，可选): 原生 FrontendTLSConfig 对象，委托 gateway-api.definitions.frontendTLSConfig 渲染；缺失或 null 时省略。

  边界: 只接收 GatewayTLSConfig 对象 map；字段类型或子模板输出非法时中断。
  入参: GatewayTLSConfig 对象 map，可包含 backend 与 frontend。
  返回值: 不含父键的 GatewayTLSConfig YAML 字段片段；无有效字段时返回空内容。

  示例:
    {{- include "gateway-api.definitions.gatewayTLSConfig" (dict "backend" (dict "clientCertificateRef" (dict "name" "client"))) }}
*/ -}}
{{- define "gateway-api.definitions.gatewayTLSConfig" -}}
  {{- /* backend（GatewayBackendTLS，可选）: 原生对象，委托 gateway-api.definitions.gatewayBackendTLS。 */ -}}
  {{- $_backendPresent := or (and (hasKey . "backend") (ne (kindOf (get . "backend")) "invalid")) (and (hasKey . "backendAlias") (ne (kindOf (get . "backendAlias")) "invalid")) }}
  {{- $backend := dict }}
  {{- if $_backendPresent }}
    {{- $_backendRaw := include "base.get" (list . "backend") }}
    {{- if ne (trim $_backendRaw) "" }}
      {{- $_backendParsed := $_backendRaw | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_backendParsed) "true" }}
        {{- fail "[gateway-api.definitions.gatewayTLSConfig] backend: must be object type" }}
      {{- end }}
      {{- if not (kindIs "map" $_backendParsed) }}
        {{- fail "[gateway-api.definitions.gatewayTLSConfig] backend: must be object type" }}
      {{- end }}
      {{- $backend = $_backendParsed }}
    {{- else }}
      {{- $_backendIsMap := or (and (hasKey . "backend") (kindIs "map" (get . "backend"))) (and (hasKey . "backendAlias") (kindIs "map" (get . "backendAlias"))) }}
      {{- if not $_backendIsMap }}
        {{- fail "[gateway-api.definitions.gatewayTLSConfig] backend: must be object type" }}
      {{- end }}
      {{- $backend = dict }}
    {{- end }}
    {{- $_backendRendered := include "gateway-api.definitions.gatewayBackendTLS" $backend | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_backendRendered) "true" }}
      {{- fail "[gateway-api.definitions.gatewayTLSConfig] backend: gateway-api.definitions.gatewayBackendTLS returned invalid YAML" }}
    {{- end }}
    {{- if $_backendRendered }}
      {{- $backend = $_backendRendered }}
    {{- else }}
      {{- $backend = dict }}
    {{- end }}
  {{- end }}

  {{- /* frontend（FrontendTLSConfig，可选）: 原生对象，缺失或 null 时省略，委托 gateway-api.definitions.frontendTLSConfig 校验 default 必填。 */ -}}
  {{- $_frontendPresent := or (and (hasKey . "frontend") (ne (kindOf (get . "frontend")) "invalid")) (and (hasKey . "frontendAlias") (ne (kindOf (get . "frontendAlias")) "invalid")) }}
  {{- $frontend := dict }}
  {{- if $_frontendPresent }}
    {{- $_frontendRaw := include "base.get" (list . "frontend") }}
    {{- if ne (trim $_frontendRaw) "" }}
      {{- $_frontendParsed := $_frontendRaw | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_frontendParsed) "true" }}
        {{- fail "[gateway-api.definitions.gatewayTLSConfig] frontend: must be object type" }}
      {{- end }}
      {{- if not (kindIs "map" $_frontendParsed) }}
        {{- fail "[gateway-api.definitions.gatewayTLSConfig] frontend: must be object type" }}
      {{- end }}
      {{- $frontend = $_frontendParsed }}
    {{- else }}
      {{- $_frontendIsMap := or (and (hasKey . "frontend") (kindIs "map" (get . "frontend"))) (and (hasKey . "frontendAlias") (kindIs "map" (get . "frontendAlias"))) }}
      {{- if not $_frontendIsMap }}
        {{- fail "[gateway-api.definitions.gatewayTLSConfig] frontend: must be object type" }}
      {{- end }}
      {{- $frontend = dict }}
    {{- end }}
    {{- $_frontendRendered := include "gateway-api.definitions.frontendTLSConfig" $frontend | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_frontendRendered) "true" }}
      {{- fail "[gateway-api.definitions.gatewayTLSConfig] frontend: gateway-api.definitions.frontendTLSConfig returned invalid YAML" }}
    {{- end }}
    {{- if $_frontendRendered }}
      {{- $frontend = $_frontendRendered }}
    {{- else }}
      {{- $frontend = dict }}
    {{- end }}
  {{- end }}

  {{- if $backend }}
    {{- include "base.field" (list "backend" $backend "base.map") }}
  {{- end }}
  {{- if $frontend }}
    {{- include "base.field" (list "frontend" $frontend "base.map") }}
  {{- end }}
{{- end }}
