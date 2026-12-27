{{- /*
  渲染 Retry 字段片段。

  行为 (按 CRD schema 字段顺序):
    - attempts (integer, 可选): 请求重试次数。
    - disableRetryOnNetworkError (boolean, 可选): 传输请求到服务器出错时是否禁用重试。
    - initialInterval (integer 或 string, 可选): 指数退避系列中的首次等待时长，最大间隔为该值的两倍；未指定时立即重试。可使用秒数或合法时长格式（见 time#ParseDuration）。
    - maxRequestBodyBytes (integer, 可选): 请求体最大字节数，默认 `-1` 表示不限制。
    - retryNonIdempotentMethod (boolean, 可选): 为非幂等方法（POST、LOCK、PATCH）启用重试。
    - status (string array, 可选): 需要重试的 HTTP 状态码范围。
    - timeout (integer 或 string, 可选): 中间件重试请求的最长时间；可使用秒数或合法时长格式（见 time#ParseDuration）。

  边界:
    - 只输出 Retry 的字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.definitions.retry] 前缀；委托 base.* 时保留其自身前缀。

  入参: Retry map。

  返回值: Retry 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.definitions.retry" (dict "attempts" 0) }}
*/ -}}
{{- define "traefik.definitions.retry" -}}
  {{- $_const := include "base.env" "" | fromYaml }}

  {{- /* attempts（integer, 可选）: 请求重试次数。 */ -}}
  {{- $_attemptsRaw := include "base.get" (list . "attempts" (dict "allowEmpty" false)) | trim }}
  {{- if $_attemptsRaw }}
    {{- $_attemptsScalar := include "base.scalar" $_attemptsRaw | fromYaml }}
    {{- $_attemptsText := $_attemptsRaw }}
    {{- if mustRegexMatch $_const.TYPES.INT $_attemptsRaw }}
      {{- $_attemptsText = $_attemptsRaw }}

    {{- else if eq $_attemptsScalar.kind "string" }}
      {{- $_attemptsText = trim $_attemptsScalar.value }}

    {{- else if or (eq $_attemptsScalar.kind "int") (eq $_attemptsScalar.kind "int64") (eq $_attemptsScalar.kind "float64") }}
      {{- $_attemptsText = $_attemptsScalar.value }}

    {{- else if ne $_attemptsScalar.kind "invalid" }}
      {{- fail (printf "[traefik.definitions.retry] attempts: must be integer type, got '%s'" $_attemptsScalar.kind) }}
    {{- end }}
    {{- if not (mustRegexMatch $_const.TYPES.INT $_attemptsText) }}
      {{- fail (printf "[traefik.definitions.retry] attempts: must be integer type, got '%s'" $_attemptsText) }}
    {{- end }}
    {{- $attempts := int (include "base.signedInt" $_attemptsText) }}
    {{- if lt $attempts 0 }}
      {{- fail (printf "[traefik.definitions.retry] attempts: minimum is 0, got '%d'" $attempts) }}
    {{- end }}
    {{- $_ := include "base.int.range" (list $attempts 0) }}
    {{- include "base.field" (list "attempts" $attempts "base.int") }}
  {{- end }}

  {{- /* disableRetryOnNetworkError（boolean, 可选）: 传输请求到服务器出错时是否禁用重试。 */ -}}
  {{- $disableRetryOnNetworkError := include "base.scalar.bool" (include "base.get" (list . "disableRetryOnNetworkError") | trim) }}
  {{- if $disableRetryOnNetworkError }}
    {{- include "base.field" (list "disableRetryOnNetworkError" $disableRetryOnNetworkError "base.bool") }}
  {{- end }}

  {{- /* initialInterval（integer 或 string, 可选）: 指数退避系列中的首次等待时长，最大间隔为该值的两倍；未指定时立即重试。可使用秒数或合法时长格式（见 time#ParseDuration）。 */ -}}
  {{- $_initialIntervalRaw := include "base.get" (list . "initialInterval" (dict "allowEmpty" false)) | trim }}
  {{- if $_initialIntervalRaw }}
    {{- $_initialIntervalScalar := include "base.scalar" $_initialIntervalRaw | fromYaml }}
    {{- if or (eq $_initialIntervalScalar.kind "int") (eq $_initialIntervalScalar.kind "int64") }}
      {{- include "base.field" (list "initialInterval" (int (include "base.signedInt" $_initialIntervalScalar.value)) "base.int") }}

    {{- else if and (eq $_initialIntervalScalar.kind "float64") (mustRegexMatch $_const.TYPES.INT $_initialIntervalScalar.value) }}
      {{- include "base.field" (list "initialInterval" (int (include "base.signedInt" $_initialIntervalScalar.value)) "base.int") }}

    {{- else if eq $_initialIntervalScalar.kind "string" }}
      {{- $initialInterval := trim $_initialIntervalScalar.value }}
      {{- if $initialInterval }}
        {{- if not (mustRegexMatch $_const.TRAEFIK.DURATION $initialInterval) }}
          {{- fail (printf "[traefik.definitions.retry] initialInterval: must match duration pattern (%s), got '%s'" $_const.TRAEFIK.DURATION $initialInterval) }}
        {{- end }}
        {{- if mustRegexMatch $_const.TYPES.INT $initialInterval }}
          {{- include "base.field" (list "initialInterval" $initialInterval "quote") }}

        {{- else }}
          {{- include "base.field" (list "initialInterval" $initialInterval) }}
        {{- end }}
      {{- end }}

    {{- else }}
      {{- fail (printf "[traefik.definitions.retry] initialInterval: must be integer or string type, got '%s'" $_initialIntervalScalar.kind) }}
    {{- end }}
  {{- end }}

  {{- /* maxRequestBodyBytes（integer, 可选）: 请求体最大字节数，默认 `-1` 表示不限制。 */ -}}
  {{- $_maxRequestBodyBytesRaw := include "base.get" (list . "maxRequestBodyBytes" (dict "allowEmpty" false)) | trim }}
  {{- if $_maxRequestBodyBytesRaw }}
    {{- $_maxRequestBodyBytesScalar := include "base.scalar" $_maxRequestBodyBytesRaw | fromYaml }}
    {{- $_maxRequestBodyBytesText := $_maxRequestBodyBytesRaw }}
    {{- if mustRegexMatch $_const.TYPES.INT $_maxRequestBodyBytesRaw }}
      {{- $_maxRequestBodyBytesText = $_maxRequestBodyBytesRaw }}

    {{- else if eq $_maxRequestBodyBytesScalar.kind "string" }}
      {{- $_maxRequestBodyBytesText = trim $_maxRequestBodyBytesScalar.value }}

    {{- else if or (eq $_maxRequestBodyBytesScalar.kind "int") (eq $_maxRequestBodyBytesScalar.kind "int64") (eq $_maxRequestBodyBytesScalar.kind "float64") }}
      {{- $_maxRequestBodyBytesText = $_maxRequestBodyBytesScalar.value }}

    {{- else if ne $_maxRequestBodyBytesScalar.kind "invalid" }}
      {{- fail (printf "[traefik.definitions.retry] maxRequestBodyBytes: must be integer type, got '%s'" $_maxRequestBodyBytesScalar.kind) }}
    {{- end }}
    {{- if not (mustRegexMatch $_const.TYPES.INT $_maxRequestBodyBytesText) }}
      {{- fail (printf "[traefik.definitions.retry] maxRequestBodyBytes: must be integer type, got '%s'" $_maxRequestBodyBytesText) }}
    {{- end }}
    {{- $maxRequestBodyBytes := int (include "base.signedInt" $_maxRequestBodyBytesText) }}
    {{- if lt $maxRequestBodyBytes -1 }}
      {{- fail (printf "[traefik.definitions.retry] maxRequestBodyBytes: minimum is -1, got '%d'" $maxRequestBodyBytes) }}
    {{- end }}
    {{- $_ := include "base.int.range" (list $maxRequestBodyBytes -1) }}
    {{- include "base.field" (list "maxRequestBodyBytes" $maxRequestBodyBytes "base.int") }}
  {{- end }}

  {{- /* retryNonIdempotentMethod（boolean, 可选）: 为非幂等方法（POST、LOCK、PATCH）启用重试。 */ -}}
  {{- $retryNonIdempotentMethod := include "base.scalar.bool" (include "base.get" (list . "retryNonIdempotentMethod") | trim) }}
  {{- if $retryNonIdempotentMethod }}
    {{- include "base.field" (list "retryNonIdempotentMethod" $retryNonIdempotentMethod "base.bool") }}
  {{- end }}

  {{- /* status（string array, 可选）: 需要重试的 HTTP 状态码范围。 */ -}}
  {{- $_statusParsed := include "base.get" (list . "status") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_statusParsed) "true" }}
    {{- fail "[traefik.definitions.retry] status: must be array type" }}
  {{- end }}
  {{- $status := list }}
  {{- range $index, $_item := $_statusParsed }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail (printf "[traefik.definitions.retry] status[%d]: must be string type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
    {{- $_value := trim $_item }}
    {{- if not (mustRegexMatch $_const.TRAEFIK.STATUS $_value) }}
      {{- fail (printf "[traefik.definitions.retry] status[%d]: '%s' does not match status pattern (%s)" $index $_value $_const.TRAEFIK.STATUS) }}
    {{- end }}
    {{- $status = mustAppend $status $_value }}
  {{- end }}
  {{- if $status }}
    {{- include "base.field" (list "status" $status "base.slice") }}
  {{- end }}

  {{- /* timeout（integer 或 string, 可选）: 中间件重试请求的最长时间；可使用秒数或合法时长格式（见 time#ParseDuration）。 */ -}}
  {{- $_timeoutRaw := include "base.get" (list . "timeout" (dict "allowEmpty" false)) | trim }}
  {{- if $_timeoutRaw }}
    {{- $_timeoutScalar := include "base.scalar" $_timeoutRaw | fromYaml }}
    {{- if or (eq $_timeoutScalar.kind "int") (eq $_timeoutScalar.kind "int64") }}
      {{- include "base.field" (list "timeout" (int (include "base.signedInt" $_timeoutScalar.value)) "base.int") }}

    {{- else if and (eq $_timeoutScalar.kind "float64") (mustRegexMatch $_const.TYPES.INT $_timeoutScalar.value) }}
      {{- include "base.field" (list "timeout" (int (include "base.signedInt" $_timeoutScalar.value)) "base.int") }}

    {{- else if eq $_timeoutScalar.kind "string" }}
      {{- $timeout := trim $_timeoutScalar.value }}
      {{- if $timeout }}
        {{- if not (mustRegexMatch $_const.TRAEFIK.DURATION $timeout) }}
          {{- fail (printf "[traefik.definitions.retry] timeout: must match duration pattern (%s), got '%s'" $_const.TRAEFIK.DURATION $timeout) }}
        {{- end }}
        {{- if mustRegexMatch $_const.TYPES.INT $timeout }}
          {{- include "base.field" (list "timeout" $timeout "quote") }}

        {{- else }}
          {{- include "base.field" (list "timeout" $timeout) }}
        {{- end }}
      {{- end }}

    {{- else }}
      {{- fail (printf "[traefik.definitions.retry] timeout: must be integer or string type, got '%s'" $_timeoutScalar.kind) }}
    {{- end }}
  {{- end }}
{{- end }}
