{{- /*
  渲染 ForwardingTimeouts 字段片段。

  行为 (按 CRD schema 字段顺序):
    - dialTimeout (integer 或 string, 可选): 建立到后端服务器的连接的最长等待时间。
    - idleConnTimeout (integer 或 string, 可选): 空闲 HTTP keep-alive 连接关闭前的最大保持时间。
    - pingTimeout (integer 或 string, 可选): HTTP/2 连接在收不到 ping 响应时被关闭的超时时间。
    - readIdleTimeout (integer 或 string, 可选): HTTP/2 连接上收不到帧时，执行基于 ping 帧的健康检查的超时时间。
    - readTimeout (integer 或 string, 可选): 读取代理服务器响应的超时，即两次连续读操作之间的间隔；期间无数据传输则关闭连接。
    - responseHeaderTimeout (integer 或 string, 可选): 完整写入请求（含请求体）后等待服务器响应头的时间。
    - writeTimeout (integer 或 string, 可选): 发送请求到代理服务器的超时，即两次连续写操作之间的间隔；期间无数据传输则关闭连接。

  边界:
    - 只输出 ForwardingTimeouts 的字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.definitions.forwardingTimeouts] 前缀；委托 base.* 时保留其自身前缀。

  入参: ForwardingTimeouts map。

  返回值: ForwardingTimeouts 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.definitions.forwardingTimeouts" (dict "dialTimeout" "1m30s") }}
*/ -}}
{{- define "traefik.definitions.forwardingTimeouts" -}}
  {{- $_const := include "base.env" "" | fromYaml }}

  {{- /* dialTimeout（integer 或 string, 可选）: 建立到后端服务器的连接的最长等待时间。 */ -}}
  {{- $_dialTimeoutRaw := include "base.get" (list . "dialTimeout" (dict "allowEmpty" false)) | trim }}
  {{- if $_dialTimeoutRaw }}
    {{- $_dialTimeoutScalar := include "base.scalar" $_dialTimeoutRaw | fromYaml }}
    {{- if or (eq $_dialTimeoutScalar.kind "int") (eq $_dialTimeoutScalar.kind "int64") }}
      {{- include "base.field" (list "dialTimeout" (int (include "base.signedInt" $_dialTimeoutScalar.value)) "base.int") }}

    {{- else if and (eq $_dialTimeoutScalar.kind "float64") (mustRegexMatch $_const.TYPES.INT $_dialTimeoutScalar.value) }}
      {{- include "base.field" (list "dialTimeout" (int (include "base.signedInt" $_dialTimeoutScalar.value)) "base.int") }}

    {{- else if eq $_dialTimeoutScalar.kind "string" }}
      {{- $dialTimeout := trim $_dialTimeoutScalar.value }}
      {{- if $dialTimeout }}
        {{- if not (mustRegexMatch $_const.TRAEFIK.DURATION $dialTimeout) }}
          {{- fail (printf "[traefik.definitions.forwardingTimeouts] dialTimeout: must match duration pattern (%s), got '%s'" $_const.TRAEFIK.DURATION $dialTimeout) }}
        {{- end }}
        {{- if mustRegexMatch $_const.TYPES.INT $dialTimeout }}
          {{- include "base.field" (list "dialTimeout" $dialTimeout "quote") }}

        {{- else }}
          {{- include "base.field" (list "dialTimeout" $dialTimeout) }}
        {{- end }}
      {{- end }}

    {{- else }}
      {{- fail (printf "[traefik.definitions.forwardingTimeouts] dialTimeout: must be integer or string type, got '%s'" $_dialTimeoutScalar.kind) }}
    {{- end }}
  {{- end }}

  {{- /* idleConnTimeout（integer 或 string, 可选）: 空闲 HTTP keep-alive 连接关闭前的最大保持时间。 */ -}}
  {{- $_idleConnTimeoutRaw := include "base.get" (list . "idleConnTimeout" (dict "allowEmpty" false)) | trim }}
  {{- if $_idleConnTimeoutRaw }}
    {{- $_idleConnTimeoutScalar := include "base.scalar" $_idleConnTimeoutRaw | fromYaml }}
    {{- if or (eq $_idleConnTimeoutScalar.kind "int") (eq $_idleConnTimeoutScalar.kind "int64") }}
      {{- include "base.field" (list "idleConnTimeout" (int (include "base.signedInt" $_idleConnTimeoutScalar.value)) "base.int") }}

    {{- else if and (eq $_idleConnTimeoutScalar.kind "float64") (mustRegexMatch $_const.TYPES.INT $_idleConnTimeoutScalar.value) }}
      {{- include "base.field" (list "idleConnTimeout" (int (include "base.signedInt" $_idleConnTimeoutScalar.value)) "base.int") }}

    {{- else if eq $_idleConnTimeoutScalar.kind "string" }}
      {{- $idleConnTimeout := trim $_idleConnTimeoutScalar.value }}
      {{- if $idleConnTimeout }}
        {{- if not (mustRegexMatch $_const.TRAEFIK.DURATION $idleConnTimeout) }}
          {{- fail (printf "[traefik.definitions.forwardingTimeouts] idleConnTimeout: must match duration pattern (%s), got '%s'" $_const.TRAEFIK.DURATION $idleConnTimeout) }}
        {{- end }}
        {{- if mustRegexMatch $_const.TYPES.INT $idleConnTimeout }}
          {{- include "base.field" (list "idleConnTimeout" $idleConnTimeout "quote") }}

        {{- else }}
          {{- include "base.field" (list "idleConnTimeout" $idleConnTimeout) }}
        {{- end }}
      {{- end }}

    {{- else }}
      {{- fail (printf "[traefik.definitions.forwardingTimeouts] idleConnTimeout: must be integer or string type, got '%s'" $_idleConnTimeoutScalar.kind) }}
    {{- end }}
  {{- end }}

  {{- /* pingTimeout（integer 或 string, 可选）: HTTP/2 连接在收不到 ping 响应时被关闭的超时时间。 */ -}}
  {{- $_pingTimeoutRaw := include "base.get" (list . "pingTimeout" (dict "allowEmpty" false)) | trim }}
  {{- if $_pingTimeoutRaw }}
    {{- $_pingTimeoutScalar := include "base.scalar" $_pingTimeoutRaw | fromYaml }}
    {{- if or (eq $_pingTimeoutScalar.kind "int") (eq $_pingTimeoutScalar.kind "int64") }}
      {{- include "base.field" (list "pingTimeout" (int (include "base.signedInt" $_pingTimeoutScalar.value)) "base.int") }}

    {{- else if and (eq $_pingTimeoutScalar.kind "float64") (mustRegexMatch $_const.TYPES.INT $_pingTimeoutScalar.value) }}
      {{- include "base.field" (list "pingTimeout" (int (include "base.signedInt" $_pingTimeoutScalar.value)) "base.int") }}

    {{- else if eq $_pingTimeoutScalar.kind "string" }}
      {{- $pingTimeout := trim $_pingTimeoutScalar.value }}
      {{- if $pingTimeout }}
        {{- if not (mustRegexMatch $_const.TRAEFIK.DURATION $pingTimeout) }}
          {{- fail (printf "[traefik.definitions.forwardingTimeouts] pingTimeout: must match duration pattern (%s), got '%s'" $_const.TRAEFIK.DURATION $pingTimeout) }}
        {{- end }}
        {{- if mustRegexMatch $_const.TYPES.INT $pingTimeout }}
          {{- include "base.field" (list "pingTimeout" $pingTimeout "quote") }}

        {{- else }}
          {{- include "base.field" (list "pingTimeout" $pingTimeout) }}
        {{- end }}
      {{- end }}

    {{- else }}
      {{- fail (printf "[traefik.definitions.forwardingTimeouts] pingTimeout: must be integer or string type, got '%s'" $_pingTimeoutScalar.kind) }}
    {{- end }}
  {{- end }}

  {{- /* readIdleTimeout（integer 或 string, 可选）: HTTP/2 连接上收不到帧时，执行基于 ping 帧的健康检查的超时时间。 */ -}}
  {{- $_readIdleTimeoutRaw := include "base.get" (list . "readIdleTimeout" (dict "allowEmpty" false)) | trim }}
  {{- if $_readIdleTimeoutRaw }}
    {{- $_readIdleTimeoutScalar := include "base.scalar" $_readIdleTimeoutRaw | fromYaml }}
    {{- if or (eq $_readIdleTimeoutScalar.kind "int") (eq $_readIdleTimeoutScalar.kind "int64") }}
      {{- include "base.field" (list "readIdleTimeout" (int (include "base.signedInt" $_readIdleTimeoutScalar.value)) "base.int") }}

    {{- else if and (eq $_readIdleTimeoutScalar.kind "float64") (mustRegexMatch $_const.TYPES.INT $_readIdleTimeoutScalar.value) }}
      {{- include "base.field" (list "readIdleTimeout" (int (include "base.signedInt" $_readIdleTimeoutScalar.value)) "base.int") }}

    {{- else if eq $_readIdleTimeoutScalar.kind "string" }}
      {{- $readIdleTimeout := trim $_readIdleTimeoutScalar.value }}
      {{- if $readIdleTimeout }}
        {{- if not (mustRegexMatch $_const.TRAEFIK.DURATION $readIdleTimeout) }}
          {{- fail (printf "[traefik.definitions.forwardingTimeouts] readIdleTimeout: must match duration pattern (%s), got '%s'" $_const.TRAEFIK.DURATION $readIdleTimeout) }}
        {{- end }}
        {{- if mustRegexMatch $_const.TYPES.INT $readIdleTimeout }}
          {{- include "base.field" (list "readIdleTimeout" $readIdleTimeout "quote") }}

        {{- else }}
          {{- include "base.field" (list "readIdleTimeout" $readIdleTimeout) }}
        {{- end }}
      {{- end }}

    {{- else }}
      {{- fail (printf "[traefik.definitions.forwardingTimeouts] readIdleTimeout: must be integer or string type, got '%s'" $_readIdleTimeoutScalar.kind) }}
    {{- end }}
  {{- end }}

  {{- /* readTimeout（integer 或 string, 可选）: 读取代理服务器响应的超时，即两次连续读操作之间的间隔；期间无数据传输则关闭连接。 */ -}}
  {{- $_readTimeoutRaw := include "base.get" (list . "readTimeout" (dict "allowEmpty" false)) | trim }}
  {{- if $_readTimeoutRaw }}
    {{- $_readTimeoutScalar := include "base.scalar" $_readTimeoutRaw | fromYaml }}
    {{- if or (eq $_readTimeoutScalar.kind "int") (eq $_readTimeoutScalar.kind "int64") }}
      {{- include "base.field" (list "readTimeout" (int (include "base.signedInt" $_readTimeoutScalar.value)) "base.int") }}

    {{- else if and (eq $_readTimeoutScalar.kind "float64") (mustRegexMatch $_const.TYPES.INT $_readTimeoutScalar.value) }}
      {{- include "base.field" (list "readTimeout" (int (include "base.signedInt" $_readTimeoutScalar.value)) "base.int") }}

    {{- else if eq $_readTimeoutScalar.kind "string" }}
      {{- $readTimeout := trim $_readTimeoutScalar.value }}
      {{- if $readTimeout }}
        {{- if not (mustRegexMatch $_const.TRAEFIK.DURATION $readTimeout) }}
          {{- fail (printf "[traefik.definitions.forwardingTimeouts] readTimeout: must match duration pattern (%s), got '%s'" $_const.TRAEFIK.DURATION $readTimeout) }}
        {{- end }}
        {{- if mustRegexMatch $_const.TYPES.INT $readTimeout }}
          {{- include "base.field" (list "readTimeout" $readTimeout "quote") }}

        {{- else }}
          {{- include "base.field" (list "readTimeout" $readTimeout) }}
        {{- end }}
      {{- end }}

    {{- else }}
      {{- fail (printf "[traefik.definitions.forwardingTimeouts] readTimeout: must be integer or string type, got '%s'" $_readTimeoutScalar.kind) }}
    {{- end }}
  {{- end }}

  {{- /* responseHeaderTimeout（integer 或 string, 可选）: 完整写入请求（含请求体）后等待服务器响应头的时间。 */ -}}
  {{- $_responseHeaderTimeoutRaw := include "base.get" (list . "responseHeaderTimeout" (dict "allowEmpty" false)) | trim }}
  {{- if $_responseHeaderTimeoutRaw }}
    {{- $_responseHeaderTimeoutScalar := include "base.scalar" $_responseHeaderTimeoutRaw | fromYaml }}
    {{- if or (eq $_responseHeaderTimeoutScalar.kind "int") (eq $_responseHeaderTimeoutScalar.kind "int64") }}
      {{- include "base.field" (list "responseHeaderTimeout" (int (include "base.signedInt" $_responseHeaderTimeoutScalar.value)) "base.int") }}

    {{- else if and (eq $_responseHeaderTimeoutScalar.kind "float64") (mustRegexMatch $_const.TYPES.INT $_responseHeaderTimeoutScalar.value) }}
      {{- include "base.field" (list "responseHeaderTimeout" (int (include "base.signedInt" $_responseHeaderTimeoutScalar.value)) "base.int") }}

    {{- else if eq $_responseHeaderTimeoutScalar.kind "string" }}
      {{- $responseHeaderTimeout := trim $_responseHeaderTimeoutScalar.value }}
      {{- if $responseHeaderTimeout }}
        {{- if not (mustRegexMatch $_const.TRAEFIK.DURATION $responseHeaderTimeout) }}
          {{- fail (printf "[traefik.definitions.forwardingTimeouts] responseHeaderTimeout: must match duration pattern (%s), got '%s'" $_const.TRAEFIK.DURATION $responseHeaderTimeout) }}
        {{- end }}
        {{- if mustRegexMatch $_const.TYPES.INT $responseHeaderTimeout }}
          {{- include "base.field" (list "responseHeaderTimeout" $responseHeaderTimeout "quote") }}

        {{- else }}
          {{- include "base.field" (list "responseHeaderTimeout" $responseHeaderTimeout) }}
        {{- end }}
      {{- end }}

    {{- else }}
      {{- fail (printf "[traefik.definitions.forwardingTimeouts] responseHeaderTimeout: must be integer or string type, got '%s'" $_responseHeaderTimeoutScalar.kind) }}
    {{- end }}
  {{- end }}

  {{- /* writeTimeout（integer 或 string, 可选）: 发送请求到代理服务器的超时，即两次连续写操作之间的间隔；期间无数据传输则关闭连接。 */ -}}
  {{- $_writeTimeoutRaw := include "base.get" (list . "writeTimeout" (dict "allowEmpty" false)) | trim }}
  {{- if $_writeTimeoutRaw }}
    {{- $_writeTimeoutScalar := include "base.scalar" $_writeTimeoutRaw | fromYaml }}
    {{- if or (eq $_writeTimeoutScalar.kind "int") (eq $_writeTimeoutScalar.kind "int64") }}
      {{- include "base.field" (list "writeTimeout" (int (include "base.signedInt" $_writeTimeoutScalar.value)) "base.int") }}

    {{- else if and (eq $_writeTimeoutScalar.kind "float64") (mustRegexMatch $_const.TYPES.INT $_writeTimeoutScalar.value) }}
      {{- include "base.field" (list "writeTimeout" (int (include "base.signedInt" $_writeTimeoutScalar.value)) "base.int") }}

    {{- else if eq $_writeTimeoutScalar.kind "string" }}
      {{- $writeTimeout := trim $_writeTimeoutScalar.value }}
      {{- if $writeTimeout }}
        {{- if not (mustRegexMatch $_const.TRAEFIK.DURATION $writeTimeout) }}
          {{- fail (printf "[traefik.definitions.forwardingTimeouts] writeTimeout: must match duration pattern (%s), got '%s'" $_const.TRAEFIK.DURATION $writeTimeout) }}
        {{- end }}
        {{- if mustRegexMatch $_const.TYPES.INT $writeTimeout }}
          {{- include "base.field" (list "writeTimeout" $writeTimeout "quote") }}

        {{- else }}
          {{- include "base.field" (list "writeTimeout" $writeTimeout) }}
        {{- end }}
      {{- end }}

    {{- else }}
      {{- fail (printf "[traefik.definitions.forwardingTimeouts] writeTimeout: must be integer or string type, got '%s'" $_writeTimeoutScalar.kind) }}
    {{- end }}
  {{- end }}
{{- end }}
