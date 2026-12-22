{{- /*
  渲染 gateway.networking.k8s.io/v1 的 FrontendTLSValidation 字段片段。

  行为 (按 API 字段顺序):
    - caCertificateRefs (ObjectReference array，必填): 只接受原生对象数组，拒绝字符串简写、空对象与 null；每项委托 gateway-api.definitions.objectReference，1～16 项并保持输入顺序；group 为 certificates.k8s.io 且 kind 为 ClusterTrustBundle 时不得设置 namespace。
    - mode (FrontendValidationModeType，可选): 接受 AllowValidOnly 与 AllowInsecureFallback，输入不区分大小写并归一化为官方值；省略时不输出，API 默认 AllowValidOnly。

  边界: 只接收 FrontendTLSValidation 对象 map；caCertificateRefs 缺失、为空、类型非法、元素非法、数量超限或 ClusterTrustBundle 引用设置 namespace，mode 枚举非法时中断。
  入参: FrontendTLSValidation 对象 map，包含必填 caCertificateRefs 与可选 mode。
  返回值: 不含父键的 FrontendTLSValidation YAML 字段片段。

  示例:
    {{- include "gateway-api.definitions.frontendTLSValidation" (dict "caCertificateRefs" (list (dict "group" "" "kind" "ConfigMap" "name" "ca")) "mode" "AllowValidOnly") }}
*/ -}}
{{- define "gateway-api.definitions.frontendTLSValidation" -}}
  {{- /* caCertificateRefs（ObjectReference array，必填）: 原生对象数组，1～16 项并保持顺序。 */ -}}
  {{- $_caCertificateRefsParsed := include "base.get" (list . "caCertificateRefs" (dict "required" true)) | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_caCertificateRefsParsed) "true" }}
    {{- fail "[gateway-api.definitions.frontendTLSValidation] caCertificateRefs: must be array type" }}
  {{- end }}
  {{- $caCertificateRefs := list }}
  {{- range $_i, $_item := $_caCertificateRefsParsed }}
    {{- if kindIs "string" $_item }}
      {{- fail (printf "[gateway-api.definitions.frontendTLSValidation] caCertificateRefs[%d]: expected object type, got 'string'" $_i) }}

    {{- else if kindIs "map" $_item }}
      {{- if not $_item }}
        {{- fail (printf "[gateway-api.definitions.frontendTLSValidation] caCertificateRefs[%d]: object must not be empty" $_i) }}
      {{- end }}

    {{- else if kindIs "invalid" $_item }}
      {{- fail (printf "[gateway-api.definitions.frontendTLSValidation] caCertificateRefs[%d]: expected object type, got 'null'" $_i) }}

    {{- else }}
      {{- fail (printf "[gateway-api.definitions.frontendTLSValidation] caCertificateRefs[%d]: expected object type, got '%s'" $_i (kindOf $_item)) }}
    {{- end }}

    {{- $_rendered := include "gateway-api.definitions.objectReference" $_item | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail (printf "[gateway-api.definitions.frontendTLSValidation] caCertificateRefs[%d]: gateway-api.definitions.objectReference returned invalid YAML" $_i) }}
    {{- end }}
    {{- if empty $_rendered }}
      {{- fail (printf "[gateway-api.definitions.frontendTLSValidation] caCertificateRefs[%d]: gateway-api.definitions.objectReference returned empty output" $_i) }}
    {{- end }}
    {{- if and (eq (get $_rendered "group") "certificates.k8s.io") (eq (get $_rendered "kind") "ClusterTrustBundle") (hasKey $_rendered "namespace") }}
      {{- fail (printf "[gateway-api.definitions.frontendTLSValidation] caCertificateRefs[%d].namespace: must not be set for ClusterTrustBundle" $_i) }}
    {{- end }}
    {{- $caCertificateRefs = mustAppend $caCertificateRefs $_rendered }}
  {{- end }}
  {{- if or (lt (len $caCertificateRefs) 1) (gt (len $caCertificateRefs) 16) }}
    {{- fail "[gateway-api.definitions.frontendTLSValidation] caCertificateRefs: expected 1 to 16 entries" }}
  {{- end }}
  {{- include "base.field" (list "caCertificateRefs" $caCertificateRefs "base.slice") }}

  {{- /* mode（FrontendValidationModeType，可选）: AllowValidOnly 或 AllowInsecureFallback，大小写不敏感归一化。 */ -}}
  {{- $allowedModes := list "AllowValidOnly" "AllowInsecureFallback" }}
  {{- $mode := "" }}
  {{- $_modeRaw := include "base.get" (list . "mode") }}
  {{- if $_modeRaw }}
    {{- $_modeValue := include "base.string.normalize" $_modeRaw | trim }}
    {{- if $_modeValue }}
      {{- $mode = include "base.string.enum" (list $_modeValue $allowedModes) }}
    {{- end }}
  {{- end }}
  {{- if $mode }}
    {{- include "base.field" (list "mode" $mode "base.string" $allowedModes) }}
  {{- end }}
{{- end }}
