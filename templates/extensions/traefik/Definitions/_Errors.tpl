{{- /*
  渲染 Errors 字段片段。

  行为 (按 CRD schema 字段顺序):
    - maxRequestBodyBytes (integer, 可选): 请求体允许的最大字节数，默认 -1 表示不限制。
    - status (string array, 可选): 应使用 fallback 服务的状态码区间列表。

  边界:
    - 只输出 Errors 的字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.definitions.errors] 前缀；委托 base.* 时保留其自身前缀。

  入参: Errors map。

  返回值: Errors 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.definitions.errors" (dict "maxRequestBodyBytes" 1) }}
*/ -}}
{{- define "traefik.definitions.errors" -}}
  {{- $_const := include "base.env" "" | fromYaml }}

  {{- /* maxRequestBodyBytes（integer, 可选）: 请求体允许的最大字节数，默认 -1 表示不限制。 */ -}}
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
      {{- fail (printf "[traefik.definitions.errors] maxRequestBodyBytes: must be integer type, got '%s'" $_maxRequestBodyBytesScalar.kind) }}
    {{- end }}
    {{- if not (mustRegexMatch $_const.TYPES.INT $_maxRequestBodyBytesText) }}
      {{- fail (printf "[traefik.definitions.errors] maxRequestBodyBytes: must be integer type, got '%s'" $_maxRequestBodyBytesText) }}
    {{- end }}
    {{- $maxRequestBodyBytes := int (include "base.signedInt" $_maxRequestBodyBytesText) }}
    {{- include "base.field" (list "maxRequestBodyBytes" $maxRequestBodyBytes "base.int") }}
  {{- end }}

  {{- /* status（string array, 可选）: 应使用 fallback 服务的状态码区间列表。 */ -}}
  {{- $_statusParsed := include "base.get" (list . "status") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_statusParsed) "true" }}
    {{- fail "[traefik.definitions.errors] status: must be array type" }}
  {{- end }}
  {{- $status := list }}
  {{- range $index, $_item := $_statusParsed }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail (printf "[traefik.definitions.errors] status[%d]: must be string type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
    {{- $status = mustAppend $status (trim $_item) }}
  {{- end }}
  {{- if $status }}
    {{- include "base.field" (list "status" $status "base.slice") }}
  {{- end }}
{{- end }}
