{{- /*
  渲染 gateway.networking.k8s.io/v1 的 GatewayBackendTLS 字段片段。

  行为 (按 API 字段顺序):
    - clientCertificateRef (SecretObjectReference，可选): 原生 SecretObjectReference 对象，委托 gateway-api.definitions.secretObjectReference 渲染；缺失或 null 时省略。

  边界: 只接收 GatewayBackendTLS 对象 map；clientCertificateRef 类型或子模板输出非法时中断。
  入参: GatewayBackendTLS 对象 map，可包含 clientCertificateRef。
  返回值: 不含父键的 GatewayBackendTLS YAML 字段片段；clientCertificateRef 缺失或 null 时返回空内容。

  示例:
    {{- include "gateway-api.definitions.gatewayBackendTLS" (dict "clientCertificateRef" (dict "name" "client")) }}
*/ -}}
{{- define "gateway-api.definitions.gatewayBackendTLS" -}}
  {{- /* clientCertificateRef（SecretObjectReference，可选）: 原生对象，委托 gateway-api.definitions.secretObjectReference。 */ -}}
  {{- $_clientCertificateRefPresent := or (and (hasKey . "clientCertificateRef") (ne (kindOf (get . "clientCertificateRef")) "invalid")) (and (hasKey . "clientCertificateRefAlias") (ne (kindOf (get . "clientCertificateRefAlias")) "invalid")) }}
  {{- if $_clientCertificateRefPresent }}
    {{- $_clientCertificateRefRaw := include "base.get" (list . "clientCertificateRef") }}
    {{- $clientCertificateRef := dict }}
    {{- if ne (trim $_clientCertificateRefRaw) "" }}
      {{- $_clientCertificateRefParsed := $_clientCertificateRefRaw | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_clientCertificateRefParsed) "true" }}
        {{- fail "[gateway-api.definitions.gatewayBackendTLS] clientCertificateRef: must be object type" }}
      {{- end }}
      {{- if not (kindIs "map" $_clientCertificateRefParsed) }}
        {{- fail "[gateway-api.definitions.gatewayBackendTLS] clientCertificateRef: must be object type" }}
      {{- end }}
      {{- $clientCertificateRef = $_clientCertificateRefParsed }}
    {{- else }}
      {{- $_clientCertificateRefIsMap := or (and (hasKey . "clientCertificateRef") (kindIs "map" (get . "clientCertificateRef"))) (and (hasKey . "clientCertificateRefAlias") (kindIs "map" (get . "clientCertificateRefAlias"))) }}
      {{- if not $_clientCertificateRefIsMap }}
        {{- fail "[gateway-api.definitions.gatewayBackendTLS] clientCertificateRef: must be object type" }}
      {{- end }}
      {{- $clientCertificateRef = dict }}
    {{- end }}
    {{- $_rendered := include "gateway-api.definitions.secretObjectReference" $clientCertificateRef | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail "[gateway-api.definitions.gatewayBackendTLS] clientCertificateRef: gateway-api.definitions.secretObjectReference returned invalid YAML" }}
    {{- end }}
    {{- if $_rendered }}
      {{- include "base.field" (list "clientCertificateRef" $_rendered "base.map") }}
    {{- end }}
  {{- end }}
{{- end }}
