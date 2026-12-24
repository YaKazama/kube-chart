{{- /*
  渲染 GCP GKE Logging 字段片段。

  行为 (按字段顺序):
    - enable (boolean, 必填): 显式 true/false 输出，缺失、null、空字符串或仅空白时中断。
    - sampleRate (number, 可选): 原生整型或浮点型数值，取值范围 0.0～1.0；配置时必须同时设置 enable: true，否则中断；缺失或空白省略。

  边界: 只输出当前层字段；enable 缺失、sampleRate 越界、非空字符串、布尔值、集合或其他非法类型时中断；未定义键忽略。

  入参: Logging 原生对象 map，包含 enable 与 sampleRate。

  返回值: Logging 的 YAML 字段片段。

  示例:
    {{- include "gcp.gke.definitions.logging" (dict "enable" true "sampleRate" 0.5) }}
*/ -}}
{{- define "gcp.gke.definitions.logging" -}}
  {{- /* enable (boolean, 必填): 是否启用访问日志记录。 */ -}}
  {{- $enable := include "base.scalar.bool" (include "base.get" (list . "enable" (dict "required" true)) | trim) }}
  {{- if not $enable }}
    {{- fail "[gcp.gke.definitions.logging] enable: required boolean field must not be empty" }}
  {{- end }}
  {{- include "base.field" (list "enable" $enable "base.bool") }}

  {{- /* sampleRate (number, 可选): 访问日志采样率。 */ -}}
  {{- $_sampleRateRaw := include "base.get" (list . "sampleRate") }}
  {{- $_sampleRateScalar := include "base.scalar" $_sampleRateRaw | fromYaml }}
  {{- $sampleRate := "" }}
  {{- if or (eq $_sampleRateScalar.kind "int") (eq $_sampleRateScalar.kind "float64") }}
    {{- $_sampleRateNumber := float64 $_sampleRateScalar.value }}
    {{- if or (lt $_sampleRateNumber 0.0) (gt $_sampleRateNumber 1.0) }}
      {{- fail "[gcp.gke.definitions.logging] sampleRate: must be in [0.0, 1.0]" }}
    {{- end }}
    {{- $sampleRate = $_sampleRateScalar.value }}
  {{- else if eq $_sampleRateScalar.kind "string" }}
    {{- if ne (trim $_sampleRateScalar.value) "" }}
      {{- fail "[gcp.gke.definitions.logging] sampleRate: must be number type, got string" }}
    {{- end }}
  {{- else if ne $_sampleRateScalar.kind "invalid" }}
    {{- fail "[gcp.gke.definitions.logging] sampleRate: must be number type" }}
  {{- end }}
  {{- if $sampleRate }}
    {{- if ne $enable "true" }}
      {{- fail "[gcp.gke.definitions.logging] sampleRate: enable must be true when sampleRate is set" }}
    {{- end }}
    {{- include "base.field" (list "sampleRate" $sampleRate "base.rawString") }}
  {{- end }}
{{- end }}
