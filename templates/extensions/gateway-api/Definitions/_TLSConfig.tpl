{{- /*
  渲染 gateway.networking.k8s.io/v1 的 TLSConfig 字段片段。

  行为 (按 API 字段顺序):
    - validation (FrontendTLSValidation，可选): 原生 FrontendTLSValidation 对象，委托 gateway-api.definitions.frontendTLSValidation 渲染；null 时省略。

  边界: 只接收 TLSConfig 对象 map；validation 类型或子模板输出非法时中断；空对象返回空内容，由调用方决定输出 `{}`。
  入参: TLSConfig 对象 map，可包含 validation。
  返回值: 不含父键的 TLSConfig YAML 字段片段；无有效字段时返回空内容。

  示例:
    {{- include "gateway-api.definitions.tlsConfig" (dict "validation" (dict "caCertificateRefs" (list (dict "group" "" "kind" "ConfigMap" "name" "ca")))) }}
*/ -}}
{{- define "gateway-api.definitions.tlsConfig" -}}
  {{- /* validation（FrontendTLSValidation，可选）: 原生对象，委托 gateway-api.definitions.frontendTLSValidation。 */ -}}
  {{- $_validationPresent := or (and (hasKey . "validation") (ne (kindOf (get . "validation")) "invalid")) (and (hasKey . "validationAlias") (ne (kindOf (get . "validationAlias")) "invalid")) }}
  {{- if $_validationPresent }}
    {{- $_validationRaw := include "base.get" (list . "validation") }}
    {{- $validation := dict }}
    {{- if ne (trim $_validationRaw) "" }}
      {{- $_validationParsed := $_validationRaw | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_validationParsed) "true" }}
        {{- fail "[gateway-api.definitions.tlsConfig] validation: must be object type" }}
      {{- end }}
      {{- if not (kindIs "map" $_validationParsed) }}
        {{- fail "[gateway-api.definitions.tlsConfig] validation: must be object type" }}
      {{- end }}
      {{- $validation = $_validationParsed }}
    {{- else }}
      {{- $_validationIsMap := or (and (hasKey . "validation") (kindIs "map" (get . "validation"))) (and (hasKey . "validationAlias") (kindIs "map" (get . "validationAlias"))) }}
      {{- if not $_validationIsMap }}
        {{- fail "[gateway-api.definitions.tlsConfig] validation: must be object type" }}
      {{- end }}
      {{- $validation = dict }}
    {{- end }}
    {{- $_rendered := include "gateway-api.definitions.frontendTLSValidation" $validation | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail "[gateway-api.definitions.tlsConfig] validation: gateway-api.definitions.frontendTLSValidation returned invalid YAML" }}
    {{- end }}
    {{- if $_rendered }}
      {{- include "base.field" (list "validation" $_rendered "base.map") }}
    {{- end }}
  {{- end }}
{{- end }}
