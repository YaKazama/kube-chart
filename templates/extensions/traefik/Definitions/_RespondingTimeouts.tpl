{{- /*
  渲染 RespondingTimeouts 字段片段。

  行为 (按 CRD schema 字段顺序):
    - readTimeout (integer 或 string, 可选): 读取请求体的最长时长。
    - writeTimeout (integer 或 string, 可选): 写响应的最长时长。

  边界:
    - 只输出 respondingTimeouts 字段片段，不输出外层结构；未知字段忽略。
    - readTimeout 与 writeTimeout 至少设置一个，否则中断渲染。
    - 两者均非零时 readTimeout 不得大于 writeTimeout（整数按秒、字符串按 ns/us/µs/ms/s/m/h 求和换算为纳秒比较），否则中断渲染。
    - 字符串形态必须匹配时长 pattern；非整数或字符串标量中断渲染；整数形态输出 integer，字符串形态按原文输出。
    - 本模板失败消息使用 [traefik.definitions.respondingTimeouts] 前缀；委托 base.* 时保留其自身前缀。

  入参: RespondingTimeouts map。

  返回值: RespondingTimeouts 的 YAML 字段片段。

  示例:
    {{- include "traefik.definitions.respondingTimeouts" (dict "readTimeout" "10s" "writeTimeout" "30s") }}
*/ -}}
{{- define "traefik.definitions.respondingTimeouts" -}}
  {{- $_const := include "base.env" "" | fromYaml }}

  {{- /* readTimeout（integer 或 string, 可选）: 读取请求体的最长时长。 */ -}}
  {{- $_readTimeoutRaw := include "base.get" (list . "readTimeout" (dict "allowEmpty" false)) | trim }}
  {{- $readTimeout := "" }}
  {{- $readTimeoutIsInt := false }}
  {{- $readTimeoutNanos := int64 0 }}
  {{- if $_readTimeoutRaw }}
    {{- $_readTimeoutScalar := include "base.scalar" $_readTimeoutRaw | fromYaml }}
    {{- if or (eq $_readTimeoutScalar.kind "int") (eq $_readTimeoutScalar.kind "int64") (and (eq $_readTimeoutScalar.kind "float64") (eq (float64 $_readTimeoutScalar.value) (floor (float64 $_readTimeoutScalar.value)))) }}
      {{- $readTimeout = include "base.signedInt" $_readTimeoutScalar.value }}
      {{- $readTimeoutIsInt = true }}
      {{- $readTimeoutNanos = mul (int $readTimeout) 1000000000 }}

    {{- else if eq $_readTimeoutScalar.kind "string" }}
      {{- $readTimeout = trim $_readTimeoutScalar.value }}
      {{- if not (mustRegexMatch $_const.TRAEFIK.DURATION $readTimeout) }}
        {{- fail (printf "[traefik.definitions.respondingTimeouts] readTimeout: must match duration pattern (%s), got '%s'" $_const.TRAEFIK.DURATION $readTimeout) }}
      {{- end }}
      {{- if mustRegexMatch $_const.TYPES.POSITIVE_INT $readTimeout }}
        {{- $readTimeoutNanos = mul (int $readTimeout) 1000000000 }}

      {{- else }}
        {{- range $_part := mustRegexFindAll $_const.TRAEFIK.DURATION_PART $readTimeout -1 }}
          {{- $_digits := $_part }}
          {{- $_factor := int64 1000000000 }}
          {{- if hasSuffix "ms" $_part }}
            {{- $_digits = trimSuffix "ms" $_part }}
            {{- $_factor = int64 1000000 }}

          {{- else if hasSuffix "ns" $_part }}
            {{- $_digits = trimSuffix "ns" $_part }}
            {{- $_factor = int64 1 }}

          {{- else if hasSuffix "us" $_part }}
            {{- $_digits = trimSuffix "us" $_part }}
            {{- $_factor = int64 1000 }}

          {{- else if hasSuffix "µs" $_part }}
            {{- $_digits = trimSuffix "µs" $_part }}
            {{- $_factor = int64 1000 }}

          {{- else if hasSuffix "s" $_part }}
            {{- $_digits = trimSuffix "s" $_part }}

          {{- else if hasSuffix "m" $_part }}
            {{- $_digits = trimSuffix "m" $_part }}
            {{- $_factor = int64 60000000000 }}

          {{- else if hasSuffix "h" $_part }}
            {{- $_digits = trimSuffix "h" $_part }}
            {{- $_factor = int64 3600000000000 }}
          {{- end }}
          {{- $readTimeoutNanos = add $readTimeoutNanos (mul (int $_digits) $_factor) }}
        {{- end }}
      {{- end }}

    {{- else }}
      {{- fail (printf "[traefik.definitions.respondingTimeouts] readTimeout: must be integer or string type, got '%s'" $_readTimeoutScalar.kind) }}
    {{- end }}
  {{- end }}

  {{- /* writeTimeout（integer 或 string, 可选）: 写响应的最长时长。 */ -}}
  {{- $_writeTimeoutRaw := include "base.get" (list . "writeTimeout" (dict "allowEmpty" false)) | trim }}
  {{- $writeTimeout := "" }}
  {{- $writeTimeoutIsInt := false }}
  {{- $writeTimeoutNanos := int64 0 }}
  {{- if $_writeTimeoutRaw }}
    {{- $_writeTimeoutScalar := include "base.scalar" $_writeTimeoutRaw | fromYaml }}
    {{- if or (eq $_writeTimeoutScalar.kind "int") (eq $_writeTimeoutScalar.kind "int64") (and (eq $_writeTimeoutScalar.kind "float64") (eq (float64 $_writeTimeoutScalar.value) (floor (float64 $_writeTimeoutScalar.value)))) }}
      {{- $writeTimeout = include "base.signedInt" $_writeTimeoutScalar.value }}
      {{- $writeTimeoutIsInt = true }}
      {{- $writeTimeoutNanos = mul (int $writeTimeout) 1000000000 }}

    {{- else if eq $_writeTimeoutScalar.kind "string" }}
      {{- $writeTimeout = trim $_writeTimeoutScalar.value }}
      {{- if not (mustRegexMatch $_const.TRAEFIK.DURATION $writeTimeout) }}
        {{- fail (printf "[traefik.definitions.respondingTimeouts] writeTimeout: must match duration pattern (%s), got '%s'" $_const.TRAEFIK.DURATION $writeTimeout) }}
      {{- end }}
      {{- if mustRegexMatch $_const.TYPES.POSITIVE_INT $writeTimeout }}
        {{- $writeTimeoutNanos = mul (int $writeTimeout) 1000000000 }}

      {{- else }}
        {{- range $_part := mustRegexFindAll $_const.TRAEFIK.DURATION_PART $writeTimeout -1 }}
          {{- $_digits := $_part }}
          {{- $_factor := int64 1000000000 }}
          {{- if hasSuffix "ms" $_part }}
            {{- $_digits = trimSuffix "ms" $_part }}
            {{- $_factor = int64 1000000 }}

          {{- else if hasSuffix "ns" $_part }}
            {{- $_digits = trimSuffix "ns" $_part }}
            {{- $_factor = int64 1 }}

          {{- else if hasSuffix "us" $_part }}
            {{- $_digits = trimSuffix "us" $_part }}
            {{- $_factor = int64 1000 }}

          {{- else if hasSuffix "µs" $_part }}
            {{- $_digits = trimSuffix "µs" $_part }}
            {{- $_factor = int64 1000 }}

          {{- else if hasSuffix "s" $_part }}
            {{- $_digits = trimSuffix "s" $_part }}

          {{- else if hasSuffix "m" $_part }}
            {{- $_digits = trimSuffix "m" $_part }}
            {{- $_factor = int64 60000000000 }}

          {{- else if hasSuffix "h" $_part }}
            {{- $_digits = trimSuffix "h" $_part }}
            {{- $_factor = int64 3600000000000 }}
          {{- end }}
          {{- $writeTimeoutNanos = add $writeTimeoutNanos (mul (int $_digits) $_factor) }}
        {{- end }}
      {{- end }}

    {{- else }}
      {{- fail (printf "[traefik.definitions.respondingTimeouts] writeTimeout: must be integer or string type, got '%s'" $_writeTimeoutScalar.kind) }}
    {{- end }}
  {{- end }}

  {{- if and (not $readTimeout) (not $writeTimeout) }}
    {{- fail "[traefik.definitions.respondingTimeouts] readTimeout: at least one of readTimeout or writeTimeout must be set" }}
  {{- end }}
  {{- if and (ne (int64 $readTimeoutNanos) (int64 0)) (ne (int64 $writeTimeoutNanos) (int64 0)) (gt $readTimeoutNanos $writeTimeoutNanos) }}
    {{- fail (printf "[traefik.definitions.respondingTimeouts] readTimeout: must be lower than or equal to writeTimeout when both are set and non-zero, got '%s' > '%s'" $readTimeout $writeTimeout) }}
  {{- end }}

  {{- if $readTimeout }}
    {{- if $readTimeoutIsInt }}
      {{- include "base.field" (list "readTimeout" (int $readTimeout) "base.int") }}

    {{- else }}
      {{- include "base.field" (list "readTimeout" $readTimeout) }}
    {{- end }}
  {{- end }}
  {{- if $writeTimeout }}
    {{- if $writeTimeoutIsInt }}
      {{- include "base.field" (list "writeTimeout" (int $writeTimeout) "base.int") }}

    {{- else }}
      {{- include "base.field" (list "writeTimeout" $writeTimeout) }}
    {{- end }}
  {{- end }}
{{- end }}
