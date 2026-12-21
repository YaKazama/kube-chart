{{- /*
  渲染 gateway.networking.k8s.io/v1 的 FrontendTLSConfig 字段片段。

  行为 (按 API 字段顺序):
    - default (TLSConfig，必填): 原生 TLSConfig 对象，允许空对象并输出 `{}`；委托 gateway-api.definitions.tlsConfig。
    - perPort (TLSPortConfig array，可选): 只接受原生对象数组，拒绝字符串简写、空对象与 null；每项委托 gateway-api.definitions.tlsPortConfig，最多 64 项并保持输入顺序；port 在 perPort 内必须唯一。

  边界: 只接收 FrontendTLSConfig 对象 map；default 缺失或非对象、perPort 非数组、元素非法、数量超限、端口重复或子模板输出非法时中断。
  入参: FrontendTLSConfig 对象 map，包含必填 default 与可选 perPort。
  返回值: 不含父键的 FrontendTLSConfig YAML 字段片段。

  示例:
    {{- include "gateway-api.definitions.frontendTLSConfig" (dict "default" (dict) "perPort" (list (dict "port" 443 "tls" (dict)))) }}
*/ -}}
{{- define "gateway-api.definitions.frontendTLSConfig" -}}
  {{- /* default（TLSConfig，必填）: 原生对象，空对象输出 `{}`；非空时委托 gateway-api.definitions.tlsConfig。 */ -}}
  {{- $_defaultPresent := or (and (hasKey . "default") (ne (kindOf (get . "default")) "invalid")) (and (hasKey . "defaultAlias") (ne (kindOf (get . "defaultAlias")) "invalid")) }}
  {{- if not $_defaultPresent }}
    {{- fail "[gateway-api.definitions.frontendTLSConfig] default: required field is missing or null" }}
  {{- end }}
  {{- $_defaultRaw := include "base.get" (list . "default") }}
  {{- $default := dict }}
  {{- if ne (trim $_defaultRaw) "" }}
    {{- $_defaultParsed := $_defaultRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_defaultParsed) "true" }}
      {{- fail "[gateway-api.definitions.frontendTLSConfig] default: must be object type" }}
    {{- end }}
    {{- if not (kindIs "map" $_defaultParsed) }}
      {{- fail "[gateway-api.definitions.frontendTLSConfig] default: must be object type" }}
    {{- end }}
    {{- $default = $_defaultParsed }}
  {{- else }}
    {{- $_defaultIsMap := or (and (hasKey . "default") (kindIs "map" (get . "default"))) (and (hasKey . "defaultAlias") (kindIs "map" (get . "defaultAlias"))) }}
    {{- if not $_defaultIsMap }}
      {{- fail "[gateway-api.definitions.frontendTLSConfig] default: must be object type" }}
    {{- end }}
    {{- $default = dict }}
  {{- end }}
  {{- $defaultOutput := dict }}
  {{- if $default }}
    {{- $_defaultRendered := include "gateway-api.definitions.tlsConfig" $default | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_defaultRendered) "true" }}
      {{- fail "[gateway-api.definitions.frontendTLSConfig] default: gateway-api.definitions.tlsConfig returned invalid YAML" }}
    {{- end }}
    {{- if $_defaultRendered }}
      {{- $defaultOutput = $_defaultRendered }}
    {{- end }}
  {{- end }}

  {{- /* perPort（TLSPortConfig array，可选）: 原生对象数组，最多 64 项，端口唯一并保持顺序。 */ -}}
  {{- $_perPortParsed := include "base.get" (list . "perPort") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_perPortParsed) "true" }}
    {{- fail "[gateway-api.definitions.frontendTLSConfig] perPort: must be array type" }}
  {{- end }}
  {{- $perPort := list }}
  {{- $seenPorts := dict }}
  {{- range $_i, $_item := $_perPortParsed }}
    {{- if kindIs "string" $_item }}
      {{- fail (printf "[gateway-api.definitions.frontendTLSConfig] perPort[%d]: expected object type, got 'string'" $_i) }}

    {{- else if kindIs "map" $_item }}
      {{- if not $_item }}
        {{- fail (printf "[gateway-api.definitions.frontendTLSConfig] perPort[%d]: object must not be empty" $_i) }}
      {{- end }}

    {{- else if kindIs "invalid" $_item }}
      {{- fail (printf "[gateway-api.definitions.frontendTLSConfig] perPort[%d]: expected object type, got 'null'" $_i) }}

    {{- else }}
      {{- fail (printf "[gateway-api.definitions.frontendTLSConfig] perPort[%d]: expected object type, got '%s'" $_i (kindOf $_item)) }}
    {{- end }}

    {{- $_rendered := include "gateway-api.definitions.tlsPortConfig" $_item | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail (printf "[gateway-api.definitions.frontendTLSConfig] perPort[%d]: gateway-api.definitions.tlsPortConfig returned invalid YAML" $_i) }}
    {{- end }}
    {{- if empty $_rendered }}
      {{- fail (printf "[gateway-api.definitions.frontendTLSConfig] perPort[%d]: gateway-api.definitions.tlsPortConfig returned empty output" $_i) }}
    {{- end }}
    {{- $_portKey := include "base.int" (get $_rendered "port") }}
    {{- if hasKey $seenPorts $_portKey }}
      {{- fail (printf "[gateway-api.definitions.frontendTLSConfig] perPort[%d].port: duplicate port '%s'" $_i $_portKey) }}
    {{- end }}
    {{- $_ := set $seenPorts $_portKey true }}
    {{- $perPort = mustAppend $perPort $_rendered }}
  {{- end }}
  {{- if gt (len $perPort) 64 }}
    {{- fail "[gateway-api.definitions.frontendTLSConfig] perPort: expected at most 64 entries" }}
  {{- end }}

  {{- include "base.field" (list "default" $defaultOutput "base.map") }}
  {{- if $perPort }}
    {{- include "base.field" (list "perPort" $perPort "base.slice") }}
  {{- end }}
{{- end }}
