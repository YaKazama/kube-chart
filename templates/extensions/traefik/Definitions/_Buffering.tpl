{{- /*
  渲染 Buffering 字段片段。

  行为 (按 CRD schema 字段顺序):
    - disableRequestBuffer (boolean, 可选): 禁用请求体缓冲，请求体会直接流式发送到后端；为 true 时不强制 maxRequestBodyBytes。
    - disableResponseBuffer (boolean, 可选): 禁用响应体缓冲，响应体会直接流式发送到客户端；SSE、gRPC streaming、长轮询等流式响应必须启用；为 true 时 不强制 maxResponseBodyBytes。
    - maxRequestBodyBytes (integer, 可选): 请求允许的最大响应体大小（字节）；超过则不转发给服务，客户端收到 413。
    - maxResponseBodyBytes (integer, 可选): 服务响应允许的最大字节数；超过则不转发给客户端，客户端收到 500。
    - memRequestBodyBytes (integer, 可选): 请求体从内存缓冲切换为磁盘缓冲的阈值（字节）。
    - memResponseBodyBytes (integer, 可选): 响应体从内存缓冲切换为磁盘缓冲的阈值（字节）。
    - retryExpression (string, 可选): 重试条件，是函数与 AND（&&）、OR（||）运算符组成的逻辑组合。

  边界:
    - 只输出 Buffering 的字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.definitions.buffering] 前缀；委托 base.* 时保留其自身前缀。

  入参: Buffering map。

  返回值: Buffering 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.definitions.buffering" (dict "disableRequestBuffer" true) }}
*/ -}}
{{- define "traefik.definitions.buffering" -}}
  {{- $_const := include "base.env" "" | fromYaml }}

  {{- /* disableRequestBuffer（boolean, 可选）: 禁用请求体缓冲，请求体会直接流式发送到后端；为 true 时不强制 maxRequestBodyBytes。 */ -}}
  {{- $disableRequestBuffer := include "base.scalar.bool" (include "base.get" (list . "disableRequestBuffer") | trim) }}
  {{- if $disableRequestBuffer }}
    {{- include "base.field" (list "disableRequestBuffer" $disableRequestBuffer "base.bool") }}
  {{- end }}

  {{- /* disableResponseBuffer（boolean, 可选）: 禁用响应体缓冲，响应体会直接流式发送到客户端；SSE、gRPC streaming、长轮询等流式响应必须启用；为 true 时 不强制 maxResponseBodyBytes。 */ -}}
  {{- $disableResponseBuffer := include "base.scalar.bool" (include "base.get" (list . "disableResponseBuffer") | trim) }}
  {{- if $disableResponseBuffer }}
    {{- include "base.field" (list "disableResponseBuffer" $disableResponseBuffer "base.bool") }}
  {{- end }}

  {{- /* maxRequestBodyBytes（integer, 可选）: 请求允许的最大响应体大小（字节）；超过则不转发给服务，客户端收到 413。 */ -}}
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
      {{- fail (printf "[traefik.definitions.buffering] maxRequestBodyBytes: must be integer type, got '%s'" $_maxRequestBodyBytesScalar.kind) }}
    {{- end }}
    {{- if not (mustRegexMatch $_const.TYPES.INT $_maxRequestBodyBytesText) }}
      {{- fail (printf "[traefik.definitions.buffering] maxRequestBodyBytes: must be integer type, got '%s'" $_maxRequestBodyBytesText) }}
    {{- end }}
    {{- $maxRequestBodyBytes := int (include "base.signedInt" $_maxRequestBodyBytesText) }}
    {{- include "base.field" (list "maxRequestBodyBytes" $maxRequestBodyBytes "base.int") }}
  {{- end }}

  {{- /* maxResponseBodyBytes（integer, 可选）: 服务响应允许的最大字节数；超过则不转发给客户端，客户端收到 500。 */ -}}
  {{- $_maxResponseBodyBytesRaw := include "base.get" (list . "maxResponseBodyBytes" (dict "allowEmpty" false)) | trim }}
  {{- if $_maxResponseBodyBytesRaw }}
    {{- $_maxResponseBodyBytesScalar := include "base.scalar" $_maxResponseBodyBytesRaw | fromYaml }}
    {{- $_maxResponseBodyBytesText := $_maxResponseBodyBytesRaw }}
    {{- if mustRegexMatch $_const.TYPES.INT $_maxResponseBodyBytesRaw }}
      {{- $_maxResponseBodyBytesText = $_maxResponseBodyBytesRaw }}

    {{- else if eq $_maxResponseBodyBytesScalar.kind "string" }}
      {{- $_maxResponseBodyBytesText = trim $_maxResponseBodyBytesScalar.value }}

    {{- else if or (eq $_maxResponseBodyBytesScalar.kind "int") (eq $_maxResponseBodyBytesScalar.kind "int64") (eq $_maxResponseBodyBytesScalar.kind "float64") }}
      {{- $_maxResponseBodyBytesText = $_maxResponseBodyBytesScalar.value }}

    {{- else if ne $_maxResponseBodyBytesScalar.kind "invalid" }}
      {{- fail (printf "[traefik.definitions.buffering] maxResponseBodyBytes: must be integer type, got '%s'" $_maxResponseBodyBytesScalar.kind) }}
    {{- end }}
    {{- if not (mustRegexMatch $_const.TYPES.INT $_maxResponseBodyBytesText) }}
      {{- fail (printf "[traefik.definitions.buffering] maxResponseBodyBytes: must be integer type, got '%s'" $_maxResponseBodyBytesText) }}
    {{- end }}
    {{- $maxResponseBodyBytes := int (include "base.signedInt" $_maxResponseBodyBytesText) }}
    {{- include "base.field" (list "maxResponseBodyBytes" $maxResponseBodyBytes "base.int") }}
  {{- end }}

  {{- /* memRequestBodyBytes（integer, 可选）: 请求体从内存缓冲切换为磁盘缓冲的阈值（字节）。 */ -}}
  {{- $_memRequestBodyBytesRaw := include "base.get" (list . "memRequestBodyBytes" (dict "allowEmpty" false)) | trim }}
  {{- if $_memRequestBodyBytesRaw }}
    {{- $_memRequestBodyBytesScalar := include "base.scalar" $_memRequestBodyBytesRaw | fromYaml }}
    {{- $_memRequestBodyBytesText := $_memRequestBodyBytesRaw }}
    {{- if mustRegexMatch $_const.TYPES.INT $_memRequestBodyBytesRaw }}
      {{- $_memRequestBodyBytesText = $_memRequestBodyBytesRaw }}

    {{- else if eq $_memRequestBodyBytesScalar.kind "string" }}
      {{- $_memRequestBodyBytesText = trim $_memRequestBodyBytesScalar.value }}

    {{- else if or (eq $_memRequestBodyBytesScalar.kind "int") (eq $_memRequestBodyBytesScalar.kind "int64") (eq $_memRequestBodyBytesScalar.kind "float64") }}
      {{- $_memRequestBodyBytesText = $_memRequestBodyBytesScalar.value }}

    {{- else if ne $_memRequestBodyBytesScalar.kind "invalid" }}
      {{- fail (printf "[traefik.definitions.buffering] memRequestBodyBytes: must be integer type, got '%s'" $_memRequestBodyBytesScalar.kind) }}
    {{- end }}
    {{- if not (mustRegexMatch $_const.TYPES.INT $_memRequestBodyBytesText) }}
      {{- fail (printf "[traefik.definitions.buffering] memRequestBodyBytes: must be integer type, got '%s'" $_memRequestBodyBytesText) }}
    {{- end }}
    {{- $memRequestBodyBytes := int (include "base.signedInt" $_memRequestBodyBytesText) }}
    {{- include "base.field" (list "memRequestBodyBytes" $memRequestBodyBytes "base.int") }}
  {{- end }}

  {{- /* memResponseBodyBytes（integer, 可选）: 响应体从内存缓冲切换为磁盘缓冲的阈值（字节）。 */ -}}
  {{- $_memResponseBodyBytesRaw := include "base.get" (list . "memResponseBodyBytes" (dict "allowEmpty" false)) | trim }}
  {{- if $_memResponseBodyBytesRaw }}
    {{- $_memResponseBodyBytesScalar := include "base.scalar" $_memResponseBodyBytesRaw | fromYaml }}
    {{- $_memResponseBodyBytesText := $_memResponseBodyBytesRaw }}
    {{- if mustRegexMatch $_const.TYPES.INT $_memResponseBodyBytesRaw }}
      {{- $_memResponseBodyBytesText = $_memResponseBodyBytesRaw }}

    {{- else if eq $_memResponseBodyBytesScalar.kind "string" }}
      {{- $_memResponseBodyBytesText = trim $_memResponseBodyBytesScalar.value }}

    {{- else if or (eq $_memResponseBodyBytesScalar.kind "int") (eq $_memResponseBodyBytesScalar.kind "int64") (eq $_memResponseBodyBytesScalar.kind "float64") }}
      {{- $_memResponseBodyBytesText = $_memResponseBodyBytesScalar.value }}

    {{- else if ne $_memResponseBodyBytesScalar.kind "invalid" }}
      {{- fail (printf "[traefik.definitions.buffering] memResponseBodyBytes: must be integer type, got '%s'" $_memResponseBodyBytesScalar.kind) }}
    {{- end }}
    {{- if not (mustRegexMatch $_const.TYPES.INT $_memResponseBodyBytesText) }}
      {{- fail (printf "[traefik.definitions.buffering] memResponseBodyBytes: must be integer type, got '%s'" $_memResponseBodyBytesText) }}
    {{- end }}
    {{- $memResponseBodyBytes := int (include "base.signedInt" $_memResponseBodyBytesText) }}
    {{- include "base.field" (list "memResponseBodyBytes" $memResponseBodyBytes "base.int") }}
  {{- end }}

  {{- /* retryExpression（string, 可选）: 重试条件，是函数与 AND（&&）、OR（||）运算符组成的逻辑组合。 */ -}}
  {{- $retryExpression := include "base.string.normalize" (include "base.get" (list . "retryExpression")) | trim }}
  {{- if $retryExpression }}
    {{- include "base.field" (list "retryExpression" $retryExpression) }}
  {{- end }}
{{- end }}
