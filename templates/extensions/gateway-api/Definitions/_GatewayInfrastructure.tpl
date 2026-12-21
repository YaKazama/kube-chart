{{- /*
  渲染 gateway.networking.k8s.io/v1 的 GatewayInfrastructure 字段片段。

  行为 (按 API 字段顺序):
    - labels (object，可选): LabelKey 到 LabelValue 的字符串映射，最多 8 项；LabelKey 最长 253 字符且须符合 AnnotationKey 格式，LabelValue 最长 63 字符且符合 LabelValue 格式；空对象或 null 时省略。
    - annotations (object，可选): AnnotationKey 到 AnnotationValue 的字符串映射，最多 16 项；键最长 253 字符且须符合 AnnotationKey 格式，值最长 4096 字符；空对象或 null 时省略。
    - parametersRef (LocalParametersReference，可选): 原生 LocalParametersReference 对象，委托 gateway-api.definitions.localParametersReference 渲染；缺失或 null 时省略。

  边界: 只接收 GatewayInfrastructure 对象 map；字段类型、数量、键值格式、parametersRef 必填字段或子模板输出非法时中断；整体空对象或 null 由调用方省略。
  入参: GatewayInfrastructure 对象 map，可包含 labels、annotations 与 parametersRef。
  返回值: 不含父键的 GatewayInfrastructure YAML 字段片段；无有效字段时返回空内容。

  示例:
    {{- include "gateway-api.definitions.gatewayInfrastructure" (dict "labels" (dict "app" "edge") "parametersRef" (dict "group" "" "kind" "ConfigMap" "name" "params")) }}
*/ -}}
{{- define "gateway-api.definitions.gatewayInfrastructure" -}}
  {{- $const := include "base.env" "" | fromYaml }}

  {{- /* labels（object，可选）: LabelKey 到 LabelValue 的映射，最多 8 项。 */ -}}
  {{- $_labels := include "base.get" (list . "labels") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_labels) "true" }}
    {{- fail "[gateway-api.definitions.gatewayInfrastructure] labels: must be object type" }}
  {{- end }}
  {{- if not (kindIs "map" $_labels) }}
    {{- fail "[gateway-api.definitions.gatewayInfrastructure] labels: must be object type" }}
  {{- end }}
  {{- if $_labels }}
    {{- if gt (len $_labels) 8 }}
      {{- fail "[gateway-api.definitions.gatewayInfrastructure] labels: expected at most 8 entries" }}
    {{- end }}
    {{- range $_key, $_value := $_labels }}
      {{- if not (kindIs "string" $_key) }}
        {{- fail (printf "[gateway-api.definitions.gatewayInfrastructure] labels: key must be string type, got '%s'" (kindOf $_key)) }}
      {{- end }}
      {{- if or (lt (len $_key) 1) (gt (len (splitList "" $_key)) 253) (not (mustRegexMatch $const.GATEWAY.BACKEND_TLS_POLICY.ANNOTATION_KEY $_key)) }}
        {{- fail (printf "[gateway-api.definitions.gatewayInfrastructure] labels.%s: expected a LabelKey up to 253 characters" $_key) }}
      {{- end }}
      {{- if not (kindIs "string" $_value) }}
        {{- fail (printf "[gateway-api.definitions.gatewayInfrastructure] labels.%s: value must be string type, got '%s'" $_key (kindOf $_value)) }}
      {{- end }}
      {{- if or (gt (len (splitList "" $_value)) 63) (not (mustRegexMatch $const.GATEWAY.GATEWAY.LABEL_VALUE $_value)) }}
        {{- fail (printf "[gateway-api.definitions.gatewayInfrastructure] labels.%s: expected a LabelValue up to 63 characters" $_key) }}
      {{- end }}
    {{- end }}
  {{- end }}

  {{- /* annotations（object，可选）: AnnotationKey 到 AnnotationValue 的映射，最多 16 项。 */ -}}
  {{- $_annotations := include "base.get" (list . "annotations") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_annotations) "true" }}
    {{- fail "[gateway-api.definitions.gatewayInfrastructure] annotations: must be object type" }}
  {{- end }}
  {{- if not (kindIs "map" $_annotations) }}
    {{- fail "[gateway-api.definitions.gatewayInfrastructure] annotations: must be object type" }}
  {{- end }}
  {{- if $_annotations }}
    {{- if gt (len $_annotations) 16 }}
      {{- fail "[gateway-api.definitions.gatewayInfrastructure] annotations: expected at most 16 entries" }}
    {{- end }}
    {{- range $_key, $_value := $_annotations }}
      {{- if not (kindIs "string" $_key) }}
        {{- fail (printf "[gateway-api.definitions.gatewayInfrastructure] annotations: key must be string type, got '%s'" (kindOf $_key)) }}
      {{- end }}
      {{- if or (lt (len $_key) 1) (gt (len (splitList "" $_key)) 253) (not (mustRegexMatch $const.GATEWAY.BACKEND_TLS_POLICY.ANNOTATION_KEY $_key)) }}
        {{- fail (printf "[gateway-api.definitions.gatewayInfrastructure] annotations.%s: expected an AnnotationKey up to 253 characters" $_key) }}
      {{- end }}
      {{- if not (kindIs "string" $_value) }}
        {{- fail (printf "[gateway-api.definitions.gatewayInfrastructure] annotations.%s: value must be string type, got '%s'" $_key (kindOf $_value)) }}
      {{- end }}
      {{- if gt (len (splitList "" $_value)) 4096 }}
        {{- fail (printf "[gateway-api.definitions.gatewayInfrastructure] annotations.%s: value must be at most 4096 characters" $_key) }}
      {{- end }}
    {{- end }}
  {{- end }}

  {{- /* parametersRef（LocalParametersReference，可选）: 原生对象，委托 gateway-api.definitions.localParametersReference。 */ -}}
  {{- $_parametersRefPresent := or (and (hasKey . "parametersRef") (ne (kindOf (get . "parametersRef")) "invalid")) (and (hasKey . "parametersRefAlias") (ne (kindOf (get . "parametersRefAlias")) "invalid")) }}
  {{- $parametersRef := dict }}
  {{- $parametersRefOutput := dict }}
  {{- if $_parametersRefPresent }}
    {{- $_parametersRefRaw := include "base.get" (list . "parametersRef") }}
    {{- if ne (trim $_parametersRefRaw) "" }}
      {{- $_parametersRefParsed := $_parametersRefRaw | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_parametersRefParsed) "true" }}
        {{- fail "[gateway-api.definitions.gatewayInfrastructure] parametersRef: must be object type" }}
      {{- end }}
      {{- if not (kindIs "map" $_parametersRefParsed) }}
        {{- fail "[gateway-api.definitions.gatewayInfrastructure] parametersRef: must be object type" }}
      {{- end }}
      {{- $parametersRef = $_parametersRefParsed }}
    {{- else }}
      {{- $_parametersRefIsMap := or (and (hasKey . "parametersRef") (kindIs "map" (get . "parametersRef"))) (and (hasKey . "parametersRefAlias") (kindIs "map" (get . "parametersRefAlias"))) }}
      {{- if not $_parametersRefIsMap }}
        {{- fail "[gateway-api.definitions.gatewayInfrastructure] parametersRef: must be object type" }}
      {{- end }}
      {{- $parametersRef = dict }}
    {{- end }}
    {{- $_parametersRefOutput := include "gateway-api.definitions.localParametersReference" $parametersRef | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_parametersRefOutput) "true" }}
      {{- fail "[gateway-api.definitions.gatewayInfrastructure] parametersRef: gateway-api.definitions.localParametersReference returned invalid YAML" }}
    {{- end }}
    {{- if $_parametersRefOutput }}
      {{- $parametersRefOutput = $_parametersRefOutput }}
    {{- end }}
  {{- end }}

  {{- if $_labels }}
    {{- include "base.field" (list "labels" $_labels "base.map") }}
  {{- end }}
  {{- if $_annotations }}
    {{- include "base.field" (list "annotations" $_annotations "base.map") }}
  {{- end }}
  {{- if $parametersRefOutput }}
    {{- include "base.field" (list "parametersRef" $parametersRefOutput "base.map") }}
  {{- end }}
{{- end }}
