{{- /*
  渲染 gateway.networking.k8s.io/v1 的 GatewayClassSpec 字段片段。

  行为 (按 API 字段顺序):
    - controllerName (GatewayController，必填): 1～253 字符的域前缀路径，如 example.net/gateway-controller；保留原拼写。
    - parametersRef (ParametersReference，可选): 接受 ParametersReference 对象或字符串简写；字符串简写由 gateway-api.definitions.parametersReference.normalize 归一化；缺失、null 或仅空白时省略。
    - description (string，可选): 去除首尾空白后最长 64 字符；缺失、null 或空白时省略。

  边界: controllerName 缺失、类型、长度或格式非法，parametersRef 空对象、类型或简写非法，description 类型或长度非法时中断渲染。
  入参: 上下文 map，GatewayClassSpec 字段直接位于 `.`，与 ObjectMeta 字段同层；可包含 controllerName、parametersRef 与 description。
  返回值: GatewayClassSpec YAML 字段片段。

  示例:
    {{- include "gateway-api.infrastructure.gatewayClassSpec" (dict "controllerName" "example.net/gateway-controller") }}
*/ -}}
{{- define "gateway-api.infrastructure.gatewayClassSpec" -}}
  {{- $const := include "base.env" "" | fromYaml }}

  {{- /* controllerName（GatewayController，必填）: 域前缀路径，最长 253 字符，保留原拼写。 */ -}}
  {{- $controllerName := include "base.string.normalize" (include "base.get" (list . "controllerName" (dict "required" true))) | trim }}
  {{- if or (not $controllerName) (gt (len (splitList "" $controllerName)) 253) (not (mustRegexMatch $const.GATEWAY.GATEWAY_CLASS.CONTROLLER $controllerName)) }}
    {{- fail "[gateway-api.infrastructure.gatewayClassSpec] controllerName: expected a domain-prefixed path up to 253 characters, e.g. example.net/gateway-controller" }}
  {{- end }}
  {{- include "base.field" (list "controllerName" (quote $controllerName) "base.rawString") }}

  {{- /* parametersRef（ParametersReference，可选）: 接受对象或字符串简写，归一化后委托 gateway-api.definitions.parametersReference 渲染。 */ -}}
  {{- $_parametersRefRaw := include "base.get" (list . "parametersRef") }}
  {{- if $_parametersRefRaw }}
    {{- $parametersRef := dict }}
    {{- $_parametersRefSkip := false }}
    {{- $_parametersRefParsed := $_parametersRefRaw | fromYaml }}
    {{- if and (ne (include "base.isFromYamlError" $_parametersRefParsed) "true") (kindIs "map" $_parametersRefParsed) }}
      {{- if not $_parametersRefParsed }}
        {{- fail "[gateway-api.infrastructure.gatewayClassSpec] parametersRef: must not be empty" }}
      {{- end }}
      {{- $parametersRef = $_parametersRefParsed }}

    {{- else }}
      {{- $_parametersRefString := include "base.string.normalize" ($_parametersRefRaw | trim) | trim }}
      {{- if $_parametersRefString }}
        {{- $parametersRef = include "gateway-api.definitions.parametersReference.normalize" (dict "key" "parametersRef" "value" $_parametersRefString) | fromYaml }}
        {{- if eq (include "base.isFromYamlError" $parametersRef) "true" }}
          {{- fail "[gateway-api.infrastructure.gatewayClassSpec] parametersRef: gateway-api.definitions.parametersReference.normalize returned invalid YAML" }}
        {{- end }}
      {{- else }}
        {{- $_parametersRefSkip = true }}
      {{- end }}
    {{- end }}
    {{- if not $_parametersRefSkip }}
      {{- $parametersRefOutput := include "gateway-api.definitions.parametersReference" $parametersRef | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $parametersRefOutput) "true" }}
        {{- fail "[gateway-api.infrastructure.gatewayClassSpec] parametersRef: gateway-api.definitions.parametersReference returned invalid YAML" }}
      {{- end }}
      {{- if empty $parametersRefOutput }}
        {{- fail "[gateway-api.infrastructure.gatewayClassSpec] parametersRef: gateway-api.definitions.parametersReference returned empty output" }}
      {{- end }}
      {{- include "base.field" (list "parametersRef" $parametersRefOutput "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* description（string，可选）: 去除首尾空白后最长 64 字符；空值省略。 */ -}}
  {{- $description := include "base.string.normalize" (include "base.get" (list . "description")) | trim }}
  {{- if $description }}
    {{- if gt (len (splitList "" $description)) 64 }}
      {{- fail "[gateway-api.infrastructure.gatewayClassSpec] description: expected at most 64 characters" }}
    {{- end }}
    {{- include "base.field" (list "description" (quote $description) "base.rawString") }}
  {{- end }}
{{- end }}
