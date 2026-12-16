{{- /*
  校验通用 Kubernetes Quantity 并保留原文本。

  行为: 接受 YAML 标量文本，按 YAML 标量语义解码并去除首尾空白，要求匹配 K8S.QUANTITY_GENERIC。

  边界: 空文本、null、bool、非 string 入参或不匹配时中断；不做 canonical form、单位换算或前导零折叠。

  入参: YAML 标量文本 string。

  返回值: 去除首尾空白后的 Quantity 文本。

  示例:
    {{- include "definitions.quantity" "500m" }}
*/ -}}
{{- define "definitions.quantity" -}}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- if not (kindIs "string" .) }}
    {{- fail (printf "[definitions.quantity] value: must be string type, got '%v' (kind: %s)" . (kindOf .)) }}
  {{- end }}
  {{- $_scalar := include "base.scalar" . | fromYaml }}
  {{- if eq $_scalar.kind "invalid" }}
    {{- fail (printf "[definitions.quantity] value: '%s' is not a valid quantity" .) }}
  {{- end }}
  {{- if eq $_scalar.kind "bool" }}
    {{- fail (printf "[definitions.quantity] value: '%s' must not be boolean" .) }}
  {{- end }}
  {{- $text := . }}
  {{- if eq $_scalar.kind "string" }}
    {{- $text = $_scalar.value }}
  {{- end }}
  {{- $text = trim $text }}
  {{- if or (eq $text "") (not (mustRegexMatch $const.K8S.QUANTITY_GENERIC $text)) }}
    {{- fail (printf "[definitions.quantity] value: '%s' is not a valid quantity" .) }}
  {{- end }}
  {{- $text }}
{{- end }}
