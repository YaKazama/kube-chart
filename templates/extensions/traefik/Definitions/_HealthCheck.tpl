{{- /*
  渲染 Healthcheck 字段片段。

  行为 (按 CRD schema 字段顺序):
    - followRedirects (boolean, 可选): 健康检查请求是否跟随重定向。
    - headers (object, 可选): 发送到健康检查端点的自定义请求头。
    - hostname (string, 可选): 健康检查请求 Host 头中的主机名。
    - interval (integer 或 string, 可选): 对健康目标执行健康检查的频率。
    - method (string, 可选): 健康检查使用的 HTTP 方法。
    - mode (string, 可选): 健康检查模式；设为 grpc 时使用 gRPC 健康检查协议探测服务器。
    - path (string, 可选): 健康检查端点的服务器 URL 路径。
    - port (integer, 可选): 健康检查端点的服务器 URL 端口。
    - scheme (string, 可选): 替换健康检查端点的服务器 URL 协议。
    - status (integer, 可选): 健康检查响应期望的 HTTP 状态码。
    - timeout (integer 或 string, 可选): Traefik 等待健康检查请求的最长时间，超时则视为服务器不健康。
    - unhealthyInterval (integer 或 string, 可选): 对不健康目标执行健康检查的频率；未设置时默认取 interval 的值。

  边界:
    - 只输出 Healthcheck 的字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.definitions.healthCheck] 前缀；委托 base.* 时保留其自身前缀。

  入参: Healthcheck map。

  返回值: Healthcheck 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.definitions.healthCheck" (dict "followRedirects" true) }}
*/ -}}
{{- define "traefik.definitions.healthCheck" -}}
  {{- $_const := include "base.env" "" | fromYaml }}

  {{- /* followRedirects（boolean, 可选）: 健康检查请求是否跟随重定向。 */ -}}
  {{- $followRedirects := include "base.scalar.bool" (include "base.get" (list . "followRedirects") | trim) }}
  {{- if $followRedirects }}
    {{- include "base.field" (list "followRedirects" $followRedirects "base.bool") }}
  {{- end }}

  {{- /* headers（object, 可选）: 发送到健康检查端点的自定义请求头。 */ -}}
  {{- $_headersParsed := include "base.get" (list . "headers") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_headersParsed) "true" }}
    {{- fail "[traefik.definitions.healthCheck] headers: must be object type" }}
  {{- end }}
  {{- range $_key, $_value := $_headersParsed }}
    {{- if not (kindIs "string" $_value) }}
      {{- fail (printf "[traefik.definitions.healthCheck] headers.%s: must be string type, got '%s'" $_key (kindOf $_value)) }}
    {{- end }}
  {{- end }}
  {{- if $_headersParsed }}
    {{- include "base.field" (list "headers" $_headersParsed "base.map") }}
  {{- end }}

  {{- /* hostname（string, 可选）: 健康检查请求 Host 头中的主机名。 */ -}}
  {{- $hostname := include "base.string.normalize" (include "base.get" (list . "hostname")) | trim }}
  {{- if $hostname }}
    {{- include "base.field" (list "hostname" $hostname) }}
  {{- end }}

  {{- /* interval（integer 或 string, 可选）: 对健康目标执行健康检查的频率。 */ -}}
  {{- $_intervalRaw := include "base.get" (list . "interval" (dict "allowEmpty" false)) | trim }}
  {{- if $_intervalRaw }}
    {{- $_intervalScalar := include "base.scalar" $_intervalRaw | fromYaml }}
    {{- if or (eq $_intervalScalar.kind "int") (eq $_intervalScalar.kind "int64") }}
      {{- include "base.field" (list "interval" (int (include "base.signedInt" $_intervalScalar.value)) "base.int") }}

    {{- else if and (eq $_intervalScalar.kind "float64") (mustRegexMatch $_const.TYPES.INT $_intervalScalar.value) }}
      {{- include "base.field" (list "interval" (int (include "base.signedInt" $_intervalScalar.value)) "base.int") }}

    {{- else if eq $_intervalScalar.kind "string" }}
      {{- $interval := trim $_intervalScalar.value }}
      {{- if $interval }}
        {{- if mustRegexMatch $_const.TYPES.INT $interval }}
          {{- include "base.field" (list "interval" $interval "quote") }}

        {{- else }}
          {{- include "base.field" (list "interval" $interval) }}
        {{- end }}
      {{- end }}

    {{- else }}
      {{- fail (printf "[traefik.definitions.healthCheck] interval: must be integer or string type, got '%s'" $_intervalScalar.kind) }}
    {{- end }}
  {{- end }}

  {{- /* method（string, 可选）: 健康检查使用的 HTTP 方法。 */ -}}
  {{- $method := include "base.string.normalize" (include "base.get" (list . "method")) | trim }}
  {{- if $method }}
    {{- include "base.field" (list "method" $method) }}
  {{- end }}

  {{- /* mode（string, 可选）: 健康检查模式；设为 grpc 时使用 gRPC 健康检查协议探测服务器。 */ -}}
  {{- $mode := include "base.string.normalize" (include "base.get" (list . "mode")) | trim }}
  {{- if $mode }}
    {{- include "base.field" (list "mode" $mode) }}
  {{- end }}

  {{- /* path（string, 可选）: 健康检查端点的服务器 URL 路径。 */ -}}
  {{- $path := include "base.string.normalize" (include "base.get" (list . "path")) | trim }}
  {{- if $path }}
    {{- include "base.field" (list "path" $path) }}
  {{- end }}

  {{- /* port（integer, 可选）: 健康检查端点的服务器 URL 端口。 */ -}}
  {{- $_portRaw := include "base.get" (list . "port" (dict "allowEmpty" false)) | trim }}
  {{- if $_portRaw }}
    {{- $_portScalar := include "base.scalar" $_portRaw | fromYaml }}
    {{- $_portText := $_portRaw }}
    {{- if mustRegexMatch $_const.TYPES.INT $_portRaw }}
      {{- $_portText = $_portRaw }}

    {{- else if eq $_portScalar.kind "string" }}
      {{- $_portText = trim $_portScalar.value }}

    {{- else if or (eq $_portScalar.kind "int") (eq $_portScalar.kind "int64") (eq $_portScalar.kind "float64") }}
      {{- $_portText = $_portScalar.value }}

    {{- else if ne $_portScalar.kind "invalid" }}
      {{- fail (printf "[traefik.definitions.healthCheck] port: must be integer type, got '%s'" $_portScalar.kind) }}
    {{- end }}
    {{- if not (mustRegexMatch $_const.TYPES.INT $_portText) }}
      {{- fail (printf "[traefik.definitions.healthCheck] port: must be integer type, got '%s'" $_portText) }}
    {{- end }}
    {{- $port := int (include "base.signedInt" $_portText) }}
    {{- include "base.field" (list "port" $port "base.int") }}
  {{- end }}

  {{- /* scheme（string, 可选）: 替换健康检查端点的服务器 URL 协议。 */ -}}
  {{- $scheme := include "base.string.normalize" (include "base.get" (list . "scheme")) | trim }}
  {{- if $scheme }}
    {{- include "base.field" (list "scheme" $scheme) }}
  {{- end }}

  {{- /* status（integer, 可选）: 健康检查响应期望的 HTTP 状态码。 */ -}}
  {{- $_statusRaw := include "base.get" (list . "status" (dict "allowEmpty" false)) | trim }}
  {{- if $_statusRaw }}
    {{- $_statusScalar := include "base.scalar" $_statusRaw | fromYaml }}
    {{- $_statusText := $_statusRaw }}
    {{- if mustRegexMatch $_const.TYPES.INT $_statusRaw }}
      {{- $_statusText = $_statusRaw }}

    {{- else if eq $_statusScalar.kind "string" }}
      {{- $_statusText = trim $_statusScalar.value }}

    {{- else if or (eq $_statusScalar.kind "int") (eq $_statusScalar.kind "int64") (eq $_statusScalar.kind "float64") }}
      {{- $_statusText = $_statusScalar.value }}

    {{- else if ne $_statusScalar.kind "invalid" }}
      {{- fail (printf "[traefik.definitions.healthCheck] status: must be integer type, got '%s'" $_statusScalar.kind) }}
    {{- end }}
    {{- if not (mustRegexMatch $_const.TYPES.INT $_statusText) }}
      {{- fail (printf "[traefik.definitions.healthCheck] status: must be integer type, got '%s'" $_statusText) }}
    {{- end }}
    {{- $status := int (include "base.signedInt" $_statusText) }}
    {{- include "base.field" (list "status" $status "base.int") }}
  {{- end }}

  {{- /* timeout（integer 或 string, 可选）: Traefik 等待健康检查请求的最长时间，超时则视为服务器不健康。 */ -}}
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
        {{- if mustRegexMatch $_const.TYPES.INT $timeout }}
          {{- include "base.field" (list "timeout" $timeout "quote") }}

        {{- else }}
          {{- include "base.field" (list "timeout" $timeout) }}
        {{- end }}
      {{- end }}

    {{- else }}
      {{- fail (printf "[traefik.definitions.healthCheck] timeout: must be integer or string type, got '%s'" $_timeoutScalar.kind) }}
    {{- end }}
  {{- end }}

  {{- /* unhealthyInterval（integer 或 string, 可选）: 对不健康目标执行健康检查的频率；未设置时默认取 interval 的值。 */ -}}
  {{- $_unhealthyIntervalRaw := include "base.get" (list . "unhealthyInterval" (dict "allowEmpty" false)) | trim }}
  {{- if $_unhealthyIntervalRaw }}
    {{- $_unhealthyIntervalScalar := include "base.scalar" $_unhealthyIntervalRaw | fromYaml }}
    {{- if or (eq $_unhealthyIntervalScalar.kind "int") (eq $_unhealthyIntervalScalar.kind "int64") }}
      {{- include "base.field" (list "unhealthyInterval" (int (include "base.signedInt" $_unhealthyIntervalScalar.value)) "base.int") }}

    {{- else if and (eq $_unhealthyIntervalScalar.kind "float64") (mustRegexMatch $_const.TYPES.INT $_unhealthyIntervalScalar.value) }}
      {{- include "base.field" (list "unhealthyInterval" (int (include "base.signedInt" $_unhealthyIntervalScalar.value)) "base.int") }}

    {{- else if eq $_unhealthyIntervalScalar.kind "string" }}
      {{- $unhealthyInterval := trim $_unhealthyIntervalScalar.value }}
      {{- if $unhealthyInterval }}
        {{- if mustRegexMatch $_const.TYPES.INT $unhealthyInterval }}
          {{- include "base.field" (list "unhealthyInterval" $unhealthyInterval "quote") }}

        {{- else }}
          {{- include "base.field" (list "unhealthyInterval" $unhealthyInterval) }}
        {{- end }}
      {{- end }}

    {{- else }}
      {{- fail (printf "[traefik.definitions.healthCheck] unhealthyInterval: must be integer or string type, got '%s'" $_unhealthyIntervalScalar.kind) }}
    {{- end }}
  {{- end }}
{{- end }}
