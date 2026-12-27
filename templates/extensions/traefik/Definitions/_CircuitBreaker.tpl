{{- /*
  渲染 CircuitBreaker 字段片段。

  行为 (按 CRD schema 字段顺序):
    - checkPeriod (integer 或 string, 可选): 处于待命状态时连续检查熔断条件的间隔时间。
    - expression (string, 可选): 触发熔断进入跳闸状态的条件表达式。
    - fallbackDuration (integer 或 string, 可选): 熔断器从跳闸状态恢复前等待的时长。
    - recoveryDuration (integer 或 string, 可选): 熔断器进入恢复状态后尝试恢复的持续时长。
    - responseCode (integer, 可选): 熔断器处于打开状态时返回的状态码。

  边界:
    - 只输出 CircuitBreaker 的字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.definitions.circuitBreaker] 前缀；委托 base.* 时保留其自身前缀。

  入参: CircuitBreaker map。

  返回值: CircuitBreaker 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.definitions.circuitBreaker" (dict "checkPeriod" "1m30s") }}
*/ -}}
{{- define "traefik.definitions.circuitBreaker" -}}
  {{- $_const := include "base.env" "" | fromYaml }}

  {{- /* checkPeriod（integer 或 string, 可选）: 处于待命状态时连续检查熔断条件的间隔时间。 */ -}}
  {{- $_checkPeriodRaw := include "base.get" (list . "checkPeriod" (dict "allowEmpty" false)) | trim }}
  {{- if $_checkPeriodRaw }}
    {{- $_checkPeriodScalar := include "base.scalar" $_checkPeriodRaw | fromYaml }}
    {{- if or (eq $_checkPeriodScalar.kind "int") (eq $_checkPeriodScalar.kind "int64") }}
      {{- include "base.field" (list "checkPeriod" (int (include "base.signedInt" $_checkPeriodScalar.value)) "base.int") }}

    {{- else if and (eq $_checkPeriodScalar.kind "float64") (mustRegexMatch $_const.TYPES.INT $_checkPeriodScalar.value) }}
      {{- include "base.field" (list "checkPeriod" (int (include "base.signedInt" $_checkPeriodScalar.value)) "base.int") }}

    {{- else if eq $_checkPeriodScalar.kind "string" }}
      {{- $checkPeriod := trim $_checkPeriodScalar.value }}
      {{- if $checkPeriod }}
        {{- if not (mustRegexMatch $_const.TRAEFIK.DURATION $checkPeriod) }}
          {{- fail (printf "[traefik.definitions.circuitBreaker] checkPeriod: must match duration pattern (%s), got '%s'" $_const.TRAEFIK.DURATION $checkPeriod) }}
        {{- end }}
        {{- if mustRegexMatch $_const.TYPES.INT $checkPeriod }}
          {{- include "base.field" (list "checkPeriod" $checkPeriod "quote") }}

        {{- else }}
          {{- include "base.field" (list "checkPeriod" $checkPeriod) }}
        {{- end }}
      {{- end }}

    {{- else }}
      {{- fail (printf "[traefik.definitions.circuitBreaker] checkPeriod: must be integer or string type, got '%s'" $_checkPeriodScalar.kind) }}
    {{- end }}
  {{- end }}

  {{- /* expression（string, 可选）: 触发熔断进入跳闸状态的条件表达式。 */ -}}
  {{- $expression := include "base.string.normalize" (include "base.get" (list . "expression")) | trim }}
  {{- if $expression }}
    {{- include "base.field" (list "expression" $expression) }}
  {{- end }}

  {{- /* fallbackDuration（integer 或 string, 可选）: 熔断器从跳闸状态恢复前等待的时长。 */ -}}
  {{- $_fallbackDurationRaw := include "base.get" (list . "fallbackDuration" (dict "allowEmpty" false)) | trim }}
  {{- if $_fallbackDurationRaw }}
    {{- $_fallbackDurationScalar := include "base.scalar" $_fallbackDurationRaw | fromYaml }}
    {{- if or (eq $_fallbackDurationScalar.kind "int") (eq $_fallbackDurationScalar.kind "int64") }}
      {{- include "base.field" (list "fallbackDuration" (int (include "base.signedInt" $_fallbackDurationScalar.value)) "base.int") }}

    {{- else if and (eq $_fallbackDurationScalar.kind "float64") (mustRegexMatch $_const.TYPES.INT $_fallbackDurationScalar.value) }}
      {{- include "base.field" (list "fallbackDuration" (int (include "base.signedInt" $_fallbackDurationScalar.value)) "base.int") }}

    {{- else if eq $_fallbackDurationScalar.kind "string" }}
      {{- $fallbackDuration := trim $_fallbackDurationScalar.value }}
      {{- if $fallbackDuration }}
        {{- if mustRegexMatch $_const.TYPES.INT $fallbackDuration }}
          {{- include "base.field" (list "fallbackDuration" $fallbackDuration "quote") }}

        {{- else }}
          {{- include "base.field" (list "fallbackDuration" $fallbackDuration) }}
        {{- end }}
      {{- end }}

    {{- else }}
      {{- fail (printf "[traefik.definitions.circuitBreaker] fallbackDuration: must be integer or string type, got '%s'" $_fallbackDurationScalar.kind) }}
    {{- end }}
  {{- end }}

  {{- /* recoveryDuration（integer 或 string, 可选）: 熔断器进入恢复状态后尝试恢复的持续时长。 */ -}}
  {{- $_recoveryDurationRaw := include "base.get" (list . "recoveryDuration" (dict "allowEmpty" false)) | trim }}
  {{- if $_recoveryDurationRaw }}
    {{- $_recoveryDurationScalar := include "base.scalar" $_recoveryDurationRaw | fromYaml }}
    {{- if or (eq $_recoveryDurationScalar.kind "int") (eq $_recoveryDurationScalar.kind "int64") }}
      {{- include "base.field" (list "recoveryDuration" (int (include "base.signedInt" $_recoveryDurationScalar.value)) "base.int") }}

    {{- else if and (eq $_recoveryDurationScalar.kind "float64") (mustRegexMatch $_const.TYPES.INT $_recoveryDurationScalar.value) }}
      {{- include "base.field" (list "recoveryDuration" (int (include "base.signedInt" $_recoveryDurationScalar.value)) "base.int") }}

    {{- else if eq $_recoveryDurationScalar.kind "string" }}
      {{- $recoveryDuration := trim $_recoveryDurationScalar.value }}
      {{- if $recoveryDuration }}
        {{- if not (mustRegexMatch $_const.TRAEFIK.DURATION $recoveryDuration) }}
          {{- fail (printf "[traefik.definitions.circuitBreaker] recoveryDuration: must match duration pattern (%s), got '%s'" $_const.TRAEFIK.DURATION $recoveryDuration) }}
        {{- end }}
        {{- if mustRegexMatch $_const.TYPES.INT $recoveryDuration }}
          {{- include "base.field" (list "recoveryDuration" $recoveryDuration "quote") }}

        {{- else }}
          {{- include "base.field" (list "recoveryDuration" $recoveryDuration) }}
        {{- end }}
      {{- end }}

    {{- else }}
      {{- fail (printf "[traefik.definitions.circuitBreaker] recoveryDuration: must be integer or string type, got '%s'" $_recoveryDurationScalar.kind) }}
    {{- end }}
  {{- end }}

  {{- /* responseCode（integer, 可选）: 熔断器处于打开状态时返回的状态码。 */ -}}
  {{- $_responseCodeRaw := include "base.get" (list . "responseCode" (dict "allowEmpty" false)) | trim }}
  {{- if $_responseCodeRaw }}
    {{- $_responseCodeScalar := include "base.scalar" $_responseCodeRaw | fromYaml }}
    {{- $_responseCodeText := $_responseCodeRaw }}
    {{- if mustRegexMatch $_const.TYPES.INT $_responseCodeRaw }}
      {{- $_responseCodeText = $_responseCodeRaw }}

    {{- else if eq $_responseCodeScalar.kind "string" }}
      {{- $_responseCodeText = trim $_responseCodeScalar.value }}

    {{- else if or (eq $_responseCodeScalar.kind "int") (eq $_responseCodeScalar.kind "int64") (eq $_responseCodeScalar.kind "float64") }}
      {{- $_responseCodeText = $_responseCodeScalar.value }}

    {{- else if ne $_responseCodeScalar.kind "invalid" }}
      {{- fail (printf "[traefik.definitions.circuitBreaker] responseCode: must be integer type, got '%s'" $_responseCodeScalar.kind) }}
    {{- end }}
    {{- if not (mustRegexMatch $_const.TYPES.INT $_responseCodeText) }}
      {{- fail (printf "[traefik.definitions.circuitBreaker] responseCode: must be integer type, got '%s'" $_responseCodeText) }}
    {{- end }}
    {{- $responseCode := int (include "base.signedInt" $_responseCodeText) }}
    {{- if or (lt $responseCode 100) (gt $responseCode 599) }}
      {{- fail (printf "[traefik.definitions.circuitBreaker] responseCode: must be in range 100-599, got '%d'" $responseCode) }}
    {{- end }}
    {{- $_ := include "base.int.range" (list $responseCode 100 599) }}
    {{- include "base.field" (list "responseCode" $responseCode "base.int") }}
  {{- end }}
{{- end }}
