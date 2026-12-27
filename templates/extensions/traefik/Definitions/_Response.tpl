{{- /*
  渲染 Response 字段片段。

  行为 (按 CRD schema 字段顺序):
    - maxRecordBodySize (integer, 可选): 记录中请求体的最大字节数；超出部分会被截断并标记为 truncated。记录体会占用内存，因此该值限制记录体占用的内存；无默认值，设置 recordBody 时必须指定；负值表 示不限制。
    - path (string, 可选): 向服务发送记录的请求路径，默认 `/`。
    - recordBody (boolean, 可选): 是否记录请求体，默认 `false`。
    - rejectOnRecordError (boolean, 可选): 是否在记录所描述的数据交付之前先发送记录：请求记录在请求到达后端之前发送，响应记录在响应到达客户端之前发 送。记录发送失败时以 Internal Server Error 拒绝请求。默认 `false`。
    - requestHeaders (string array, 可选): 记录中描述的请求头（连同请求行）；使响应记录无需对应的请求记录也能被理解与关联。
    - service (Service, 可选): 记录发送的目标 Kubernetes Service 引用。
    - timeout (integer 或 string, 可选): 发送记录的最大允许时长；可使用秒数或合法时长格式（见 https://pkg.go.dev/time#ParseDuration）。默认 `10s`。

  边界:
    - 只输出 Response 的字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.definitions.response] 前缀；委托 base.* 时保留其自身前缀。

  入参: Response map。

  返回值: Response 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.definitions.response" (dict "maxRecordBodySize" 0) }}
*/ -}}
{{- define "traefik.definitions.response" -}}
  {{- $_const := include "base.env" "" | fromYaml }}

  {{- /* maxRecordBodySize（integer, 可选）: 记录中请求体的最大字节数；超出部分会被截断并标记为 truncated。记录体会占用内存，因此该值限制记录体占用的内存；无默认值，设置 recordBody 时必须指定；负值表 示不限制。 */ -}}
  {{- $_maxRecordBodySizeRaw := include "base.get" (list . "maxRecordBodySize" (dict "allowEmpty" false)) | trim }}
  {{- if $_maxRecordBodySizeRaw }}
    {{- $_maxRecordBodySizeScalar := include "base.scalar" $_maxRecordBodySizeRaw | fromYaml }}
    {{- $_maxRecordBodySizeText := $_maxRecordBodySizeRaw }}
    {{- if mustRegexMatch $_const.TYPES.INT $_maxRecordBodySizeRaw }}
      {{- $_maxRecordBodySizeText = $_maxRecordBodySizeRaw }}

    {{- else if eq $_maxRecordBodySizeScalar.kind "string" }}
      {{- $_maxRecordBodySizeText = trim $_maxRecordBodySizeScalar.value }}

    {{- else if or (eq $_maxRecordBodySizeScalar.kind "int") (eq $_maxRecordBodySizeScalar.kind "int64") (eq $_maxRecordBodySizeScalar.kind "float64") }}
      {{- $_maxRecordBodySizeText = $_maxRecordBodySizeScalar.value }}

    {{- else if ne $_maxRecordBodySizeScalar.kind "invalid" }}
      {{- fail (printf "[traefik.definitions.response] maxRecordBodySize: must be integer type, got '%s'" $_maxRecordBodySizeScalar.kind) }}
    {{- end }}
    {{- if not (mustRegexMatch $_const.TYPES.INT $_maxRecordBodySizeText) }}
      {{- fail (printf "[traefik.definitions.response] maxRecordBodySize: must be integer type, got '%s'" $_maxRecordBodySizeText) }}
    {{- end }}
    {{- $maxRecordBodySize := int (include "base.signedInt" $_maxRecordBodySizeText) }}
    {{- if lt $maxRecordBodySize -1 }}
      {{- fail (printf "[traefik.definitions.response] maxRecordBodySize: minimum is -1, got '%d'" $maxRecordBodySize) }}
    {{- end }}
    {{- $_ := include "base.int.range" (list $maxRecordBodySize -1) }}
    {{- include "base.field" (list "maxRecordBodySize" $maxRecordBodySize "base.int") }}
  {{- end }}

  {{- /* path（string, 可选）: 向服务发送记录的请求路径，默认 `/`。 */ -}}
  {{- $path := include "base.string.normalize" (include "base.get" (list . "path")) | trim }}
  {{- if $path }}
    {{- include "base.field" (list "path" $path) }}
  {{- end }}

  {{- /* recordBody（boolean, 可选）: 是否记录请求体，默认 `false`。 */ -}}
  {{- $recordBody := include "base.scalar.bool" (include "base.get" (list . "recordBody") | trim) }}
  {{- if $recordBody }}
    {{- include "base.field" (list "recordBody" $recordBody "base.bool") }}
  {{- end }}

  {{- /* rejectOnRecordError（boolean, 可选）: 是否在记录所描述的数据交付之前先发送记录：请求记录在请求到达后端之前发送，响应记录在响应到达客户端之前发 送。记录发送失败时以 Internal Server Error 拒绝请求。默认 `false`。 */ -}}
  {{- $rejectOnRecordError := include "base.scalar.bool" (include "base.get" (list . "rejectOnRecordError") | trim) }}
  {{- if $rejectOnRecordError }}
    {{- include "base.field" (list "rejectOnRecordError" $rejectOnRecordError "base.bool") }}
  {{- end }}

  {{- /* requestHeaders（string array, 可选）: 记录中描述的请求头（连同请求行）；使响应记录无需对应的请求记录也能被理解与关联。 */ -}}
  {{- $_requestHeadersParsed := include "base.get" (list . "requestHeaders") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_requestHeadersParsed) "true" }}
    {{- fail "[traefik.definitions.response] requestHeaders: must be array type" }}
  {{- end }}
  {{- $requestHeaders := list }}
  {{- range $index, $_item := $_requestHeadersParsed }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail (printf "[traefik.definitions.response] requestHeaders[%d]: must be string type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
    {{- $requestHeaders = mustAppend $requestHeaders (trim $_item) }}
  {{- end }}
  {{- if $requestHeaders }}
    {{- include "base.field" (list "requestHeaders" $requestHeaders "base.slice") }}
  {{- end }}

  {{- /* service（Service, 可选）: 记录发送的目标 Kubernetes Service 引用。 */ -}}
  {{- $_serviceRaw := include "base.get" (list . "service") | trim }}
  {{- if $_serviceRaw }}
    {{- $_serviceParsed := $_serviceRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_serviceParsed) "true" }}
      {{- fail "[traefik.definitions.response] service: must be object type" }}
    {{- end }}
    {{- $_serviceRendered := include "traefik.definitions.service" $_serviceParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_serviceRendered) "true" }}
      {{- fail "[traefik.definitions.response] service: traefik.definitions.service returned invalid YAML" }}
    {{- end }}
    {{- if $_serviceRendered }}
      {{- include "base.field" (list "service" $_serviceRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* timeout（integer 或 string, 可选）: 发送记录的最大允许时长；可使用秒数或合法时长格式（见 https://pkg.go.dev/time#ParseDuration）。默认 `10s`。 */ -}}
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
          {{- fail (printf "[traefik.definitions.response] timeout: must match duration pattern (%s), got '%s'" $_const.TRAEFIK.DURATION $timeout) }}
        {{- end }}
        {{- if mustRegexMatch $_const.TYPES.INT $timeout }}
          {{- include "base.field" (list "timeout" $timeout "quote") }}

        {{- else }}
          {{- include "base.field" (list "timeout" $timeout) }}
        {{- end }}
      {{- end }}

    {{- else }}
      {{- fail (printf "[traefik.definitions.response] timeout: must be integer or string type, got '%s'" $_timeoutScalar.kind) }}
    {{- end }}
  {{- end }}
{{- end }}
