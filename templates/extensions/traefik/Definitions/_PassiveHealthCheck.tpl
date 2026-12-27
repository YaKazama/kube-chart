{{- /*
  渲染 PassiveHealthCheck 字段片段。

  行为 (按 CRD schema 字段顺序):
    - failureWindow (integer 或 string, 可选): 被动健康检查的失败窗口：失败尝试必须落在该时间窗内才会把服务器标记为不健康，同时也决定标记后的持续时间。
    - maxFailedAttempts (integer, 可选): 在失败窗口内允许的连续失败次数，超过后把服务器标记为不健康。

  边界:
    - 只输出 PassiveHealthCheck 的字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.definitions.passiveHealthCheck] 前缀；委托 base.* 时保留其自身前缀。

  入参: PassiveHealthCheck map。

  返回值: PassiveHealthCheck 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.definitions.passiveHealthCheck" (dict "failureWindow" 8080) }}
*/ -}}
{{- define "traefik.definitions.passiveHealthCheck" -}}
  {{- $_const := include "base.env" "" | fromYaml }}

  {{- /* failureWindow（integer 或 string, 可选）: 被动健康检查的失败窗口：失败尝试必须落在该时间窗内才会把服务器标记为不健康，同时也决定标记后的持续时间。 */ -}}
  {{- $_failureWindowRaw := include "base.get" (list . "failureWindow" (dict "allowEmpty" false)) | trim }}
  {{- if $_failureWindowRaw }}
    {{- $_failureWindowScalar := include "base.scalar" $_failureWindowRaw | fromYaml }}
    {{- if or (eq $_failureWindowScalar.kind "int") (eq $_failureWindowScalar.kind "int64") }}
      {{- include "base.field" (list "failureWindow" (int (include "base.signedInt" $_failureWindowScalar.value)) "base.int") }}

    {{- else if and (eq $_failureWindowScalar.kind "float64") (mustRegexMatch $_const.TYPES.INT $_failureWindowScalar.value) }}
      {{- include "base.field" (list "failureWindow" (int (include "base.signedInt" $_failureWindowScalar.value)) "base.int") }}

    {{- else if eq $_failureWindowScalar.kind "string" }}
      {{- $failureWindow := trim $_failureWindowScalar.value }}
      {{- if $failureWindow }}
        {{- if mustRegexMatch $_const.TYPES.INT $failureWindow }}
          {{- include "base.field" (list "failureWindow" $failureWindow "quote") }}

        {{- else }}
          {{- include "base.field" (list "failureWindow" $failureWindow) }}
        {{- end }}
      {{- end }}

    {{- else }}
      {{- fail (printf "[traefik.definitions.passiveHealthCheck] failureWindow: must be integer or string type, got '%s'" $_failureWindowScalar.kind) }}
    {{- end }}
  {{- end }}

  {{- /* maxFailedAttempts（integer, 可选）: 在失败窗口内允许的连续失败次数，超过后把服务器标记为不健康。 */ -}}
  {{- $_maxFailedAttemptsRaw := include "base.get" (list . "maxFailedAttempts" (dict "allowEmpty" false)) | trim }}
  {{- if $_maxFailedAttemptsRaw }}
    {{- $_maxFailedAttemptsScalar := include "base.scalar" $_maxFailedAttemptsRaw | fromYaml }}
    {{- $_maxFailedAttemptsText := $_maxFailedAttemptsRaw }}
    {{- if mustRegexMatch $_const.TYPES.INT $_maxFailedAttemptsRaw }}
      {{- $_maxFailedAttemptsText = $_maxFailedAttemptsRaw }}

    {{- else if eq $_maxFailedAttemptsScalar.kind "string" }}
      {{- $_maxFailedAttemptsText = trim $_maxFailedAttemptsScalar.value }}

    {{- else if or (eq $_maxFailedAttemptsScalar.kind "int") (eq $_maxFailedAttemptsScalar.kind "int64") (eq $_maxFailedAttemptsScalar.kind "float64") }}
      {{- $_maxFailedAttemptsText = $_maxFailedAttemptsScalar.value }}

    {{- else if ne $_maxFailedAttemptsScalar.kind "invalid" }}
      {{- fail (printf "[traefik.definitions.passiveHealthCheck] maxFailedAttempts: must be integer type, got '%s'" $_maxFailedAttemptsScalar.kind) }}
    {{- end }}
    {{- if not (mustRegexMatch $_const.TYPES.INT $_maxFailedAttemptsText) }}
      {{- fail (printf "[traefik.definitions.passiveHealthCheck] maxFailedAttempts: must be integer type, got '%s'" $_maxFailedAttemptsText) }}
    {{- end }}
    {{- $maxFailedAttempts := int (include "base.signedInt" $_maxFailedAttemptsText) }}
    {{- include "base.field" (list "maxFailedAttempts" $maxFailedAttempts "base.int") }}
  {{- end }}
{{- end }}
