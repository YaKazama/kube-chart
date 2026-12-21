{{- /*
  渲染 gateway.networking.k8s.io/v1 的 ListenerTLSConfig 字段片段。

  行为 (按 API 字段顺序):
    - mode (TLSModeType，可选): 接受 Terminate 或 Passthrough，输入不区分大小写并归一化为官方值；省略时不输出，生效默认值为 Terminate。
    - certificateRefs (SecretObjectReference array，条件必填): 只接受原生对象数组，拒绝字符串简写、空对象与 null；最多 64 项并保持输入顺序；生效 mode 为 Terminate 时至少 1 项；空结果省略。
    - options (object，可选): AnnotationKey 到 AnnotationValue 的字符串映射，最多 16 项，值最长 4096 字符；空对象或 null 时省略。

  边界: 只接收 ListenerTLSConfig 对象 map；mode 非法、证书引用类型或格式非法、数量超限、Terminate 缺少证书或 options 非法时中断。
  入参: ListenerTLSConfig 对象 map，可包含 mode、certificateRefs 与 options。
  返回值: 不含父键的 ListenerTLSConfig YAML 字段片段。

  示例:
    {{- include "gateway-api.definitions.listenerTLSConfig" (dict "mode" "Terminate" "certificateRefs" (list (dict "name" "tls" "namespace" "infra"))) }}
*/ -}}
{{- define "gateway-api.definitions.listenerTLSConfig" -}}
  {{- $const := include "base.env" "" | fromYaml }}

  {{- /* mode（TLSModeType，可选）: Terminate 或 Passthrough，大小写不敏感归一化；省略时由 API 默认 Terminate。 */ -}}
  {{- $allowedModes := list "Terminate" "Passthrough" }}
  {{- $mode := "" }}
  {{- $_modeRaw := include "base.get" (list . "mode") }}
  {{- if $_modeRaw }}
    {{- $_modeValue := include "base.string.normalize" $_modeRaw | trim }}
    {{- if $_modeValue }}
      {{- $mode = include "base.string.enum" (list $_modeValue $allowedModes) }}
    {{- end }}
  {{- end }}
  {{- $effectiveMode := default "Terminate" $mode }}

  {{- /* certificateRefs（SecretObjectReference array，条件必填）: 原生对象数组，最多 64 项，Terminate 模式至少 1 项。 */ -}}
  {{- $_certificateRefsParsed := include "base.get" (list . "certificateRefs") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_certificateRefsParsed) "true" }}
    {{- fail "[gateway-api.definitions.listenerTLSConfig] certificateRefs: must be array type" }}
  {{- end }}
  {{- $certificateRefs := list }}
  {{- range $_i, $_item := $_certificateRefsParsed }}
    {{- if kindIs "string" $_item }}
      {{- fail (printf "[gateway-api.definitions.listenerTLSConfig] certificateRefs[%d]: expected object type, got 'string'" $_i) }}

    {{- else if kindIs "map" $_item }}
      {{- if not $_item }}
        {{- fail (printf "[gateway-api.definitions.listenerTLSConfig] certificateRefs[%d]: object must not be empty" $_i) }}
      {{- end }}

    {{- else if kindIs "invalid" $_item }}
      {{- fail (printf "[gateway-api.definitions.listenerTLSConfig] certificateRefs[%d]: expected object type, got 'null'" $_i) }}

    {{- else }}
      {{- fail (printf "[gateway-api.definitions.listenerTLSConfig] certificateRefs[%d]: expected object type, got '%s'" $_i (kindOf $_item)) }}
    {{- end }}

    {{- $_rendered := include "gateway-api.definitions.secretObjectReference" $_item | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail (printf "[gateway-api.definitions.listenerTLSConfig] certificateRefs[%d]: gateway-api.definitions.secretObjectReference returned invalid YAML" $_i) }}
    {{- end }}
    {{- if empty $_rendered }}
      {{- fail (printf "[gateway-api.definitions.listenerTLSConfig] certificateRefs[%d]: gateway-api.definitions.secretObjectReference returned empty output" $_i) }}
    {{- end }}
    {{- $certificateRefs = mustAppend $certificateRefs $_rendered }}
  {{- end }}
  {{- if gt (len $certificateRefs) 64 }}
    {{- fail "[gateway-api.definitions.listenerTLSConfig] certificateRefs: expected at most 64 entries" }}
  {{- end }}
  {{- if and (eq $effectiveMode "Terminate") (not $certificateRefs) }}
    {{- fail "[gateway-api.definitions.listenerTLSConfig] certificateRefs: required when mode is Terminate" }}
  {{- end }}

  {{- /* options（object，可选）: AnnotationKey 到 AnnotationValue 的映射，最多 16 项。 */ -}}
  {{- $_options := include "base.get" (list . "options") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_options) "true" }}
    {{- fail "[gateway-api.definitions.listenerTLSConfig] options: must be object type" }}
  {{- end }}
  {{- if not (kindIs "map" $_options) }}
    {{- fail "[gateway-api.definitions.listenerTLSConfig] options: must be object type" }}
  {{- end }}
  {{- if $_options }}
    {{- if gt (len $_options) 16 }}
      {{- fail "[gateway-api.definitions.listenerTLSConfig] options: expected at most 16 entries" }}
    {{- end }}
    {{- range $_key, $_value := $_options }}
      {{- if not (kindIs "string" $_key) }}
        {{- fail (printf "[gateway-api.definitions.listenerTLSConfig] options: key must be string type, got '%s'" (kindOf $_key)) }}
      {{- end }}
      {{- if or (lt (len $_key) 1) (gt (len (splitList "" $_key)) 253) (not (mustRegexMatch $const.GATEWAY.BACKEND_TLS_POLICY.ANNOTATION_KEY $_key)) }}
        {{- fail (printf "[gateway-api.definitions.listenerTLSConfig] options.%s: expected an AnnotationKey up to 253 characters" $_key) }}
      {{- end }}
      {{- if not (kindIs "string" $_value) }}
        {{- fail (printf "[gateway-api.definitions.listenerTLSConfig] options.%s: value must be string type, got '%s'" $_key (kindOf $_value)) }}
      {{- end }}
      {{- if gt (len (splitList "" $_value)) 4096 }}
        {{- fail (printf "[gateway-api.definitions.listenerTLSConfig] options.%s: value must be at most 4096 characters" $_key) }}
      {{- end }}
    {{- end }}
  {{- end }}

  {{- if $mode }}
    {{- include "base.field" (list "mode" $mode "base.string" $allowedModes) }}
  {{- end }}
  {{- if $certificateRefs }}
    {{- include "base.field" (list "certificateRefs" $certificateRefs "base.slice") }}
  {{- end }}
  {{- if $_options }}
    {{- include "base.field" (list "options" $_options "base.map") }}
  {{- end }}
{{- end }}
