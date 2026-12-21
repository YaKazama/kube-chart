{{- /*
  渲染 gateway.networking.k8s.io/v1 的 TLSPortConfig 字段片段。

  行为 (按 API 字段顺序):
    - port (PortNumber，必填): 1～65535 的整数端口。
    - tls (TLSConfig，必填): 原生 TLSConfig 对象，允许空对象并输出 `{}`；委托 gateway-api.definitions.tlsConfig。

  边界: 只接收 TLSPortConfig 对象 map；port 缺失或越界、tls 缺失或非对象、子模板输出非法时中断。
  入参: TLSPortConfig 对象 map，包含必填 port 与 tls。
  返回值: 不含父键的 TLSPortConfig YAML 字段片段。

  示例:
    {{- include "gateway-api.definitions.tlsPortConfig" (dict "port" 443 "tls" (dict)) }}
*/ -}}
{{- define "gateway-api.definitions.tlsPortConfig" -}}
  {{- /* port（PortNumber，必填）: 1～65535 端口号。 */ -}}
  {{- $port := include "base.scalar.int" (include "base.get" (list . "port" (dict "allowEmpty" false "required" true))) }}
  {{- $portValue := "" }}
  {{- if ne $port "" }}
    {{- $portValue = include "base.port" $port }}
  {{- end }}

  {{- /* tls（TLSConfig，必填）: 原生对象，空对象输出 `{}`。 */ -}}
  {{- $_tlsPresent := or (and (hasKey . "tls") (ne (kindOf (get . "tls")) "invalid")) (and (hasKey . "tlsAlias") (ne (kindOf (get . "tlsAlias")) "invalid")) }}
  {{- if not $_tlsPresent }}
    {{- fail "[gateway-api.definitions.tlsPortConfig] tls: required field is missing or null" }}
  {{- end }}
  {{- $_tlsRaw := include "base.get" (list . "tls") }}
  {{- $tls := dict }}
  {{- if ne (trim $_tlsRaw) "" }}
    {{- $_tlsParsed := $_tlsRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_tlsParsed) "true" }}
      {{- fail "[gateway-api.definitions.tlsPortConfig] tls: must be object type" }}
    {{- end }}
    {{- if not (kindIs "map" $_tlsParsed) }}
      {{- fail "[gateway-api.definitions.tlsPortConfig] tls: must be object type" }}
    {{- end }}
    {{- $tls = $_tlsParsed }}
  {{- else }}
    {{- $_tlsIsMap := or (and (hasKey . "tls") (kindIs "map" (get . "tls"))) (and (hasKey . "tlsAlias") (kindIs "map" (get . "tlsAlias"))) }}
    {{- if not $_tlsIsMap }}
      {{- fail "[gateway-api.definitions.tlsPortConfig] tls: must be object type" }}
    {{- end }}
    {{- $tls = dict }}
  {{- end }}
  {{- $tlsOutput := dict }}
  {{- if $tls }}
    {{- $_tlsRendered := include "gateway-api.definitions.tlsConfig" $tls | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_tlsRendered) "true" }}
      {{- fail "[gateway-api.definitions.tlsPortConfig] tls: gateway-api.definitions.tlsConfig returned invalid YAML" }}
    {{- end }}
    {{- if $_tlsRendered }}
      {{- $tlsOutput = $_tlsRendered }}
    {{- end }}
  {{- end }}

  {{- if ne $portValue "" }}
    {{- include "base.field" (list "port" $portValue "base.int") }}
  {{- end }}
  {{- include "base.field" (list "tls" $tlsOutput "base.map") }}
{{- end }}
