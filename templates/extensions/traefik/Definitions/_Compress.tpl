{{- /*
  渲染 Compress 字段片段。

  行为 (按 CRD schema 字段顺序):
    - defaultEncoding (string, 可选): 请求中没有 `Accept-Encoding` 头或包含通配符 `*` 时使用的默认编码。
    - encodings (string array, 可选): 支持的压缩算法列表。
    - excludedContentTypes (string array, 可选): 压缩前用于比对请求与响应 Content-Type 头的内容类型列表；`application/grpc` 始终被排除。
    - includedContentTypes (string array, 可选): 压缩前用于比对响应 Content-Type 头的内容类型列表。
    - minResponseBodyBytes (integer, 可选): 响应体要被压缩所需的最小字节数。

  边界:
    - 只输出 Compress 的字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.definitions.compress] 前缀；委托 base.* 时保留其自身前缀。

  入参: Compress map。

  返回值: Compress 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.definitions.compress" (dict "defaultEncoding" "example") }}
*/ -}}
{{- define "traefik.definitions.compress" -}}
  {{- $_const := include "base.env" "" | fromYaml }}

  {{- /* defaultEncoding（string, 可选）: 请求中没有 `Accept-Encoding` 头或包含通配符 `*` 时使用的默认编码。 */ -}}
  {{- $defaultEncoding := include "base.string.normalize" (include "base.get" (list . "defaultEncoding")) | trim }}
  {{- if $defaultEncoding }}
    {{- include "base.field" (list "defaultEncoding" $defaultEncoding) }}
  {{- end }}

  {{- /* encodings（string array, 可选）: 支持的压缩算法列表。 */ -}}
  {{- $_encodingsParsed := include "base.get" (list . "encodings") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_encodingsParsed) "true" }}
    {{- fail "[traefik.definitions.compress] encodings: must be array type" }}
  {{- end }}
  {{- $encodings := list }}
  {{- range $index, $_item := $_encodingsParsed }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail (printf "[traefik.definitions.compress] encodings[%d]: must be string type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
    {{- $encodings = mustAppend $encodings (trim $_item) }}
  {{- end }}
  {{- if $encodings }}
    {{- include "base.field" (list "encodings" $encodings "base.slice") }}
  {{- end }}

  {{- /* excludedContentTypes（string array, 可选）: 压缩前用于比对请求与响应 Content-Type 头的内容类型列表；`application/grpc` 始终被排除。 */ -}}
  {{- $_excludedContentTypesParsed := include "base.get" (list . "excludedContentTypes") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_excludedContentTypesParsed) "true" }}
    {{- fail "[traefik.definitions.compress] excludedContentTypes: must be array type" }}
  {{- end }}
  {{- $excludedContentTypes := list }}
  {{- range $index, $_item := $_excludedContentTypesParsed }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail (printf "[traefik.definitions.compress] excludedContentTypes[%d]: must be string type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
    {{- $excludedContentTypes = mustAppend $excludedContentTypes (trim $_item) }}
  {{- end }}
  {{- if $excludedContentTypes }}
    {{- include "base.field" (list "excludedContentTypes" $excludedContentTypes "base.slice") }}
  {{- end }}

  {{- /* includedContentTypes（string array, 可选）: 压缩前用于比对响应 Content-Type 头的内容类型列表。 */ -}}
  {{- $_includedContentTypesParsed := include "base.get" (list . "includedContentTypes") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_includedContentTypesParsed) "true" }}
    {{- fail "[traefik.definitions.compress] includedContentTypes: must be array type" }}
  {{- end }}
  {{- $includedContentTypes := list }}
  {{- range $index, $_item := $_includedContentTypesParsed }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail (printf "[traefik.definitions.compress] includedContentTypes[%d]: must be string type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
    {{- $includedContentTypes = mustAppend $includedContentTypes (trim $_item) }}
  {{- end }}
  {{- if $includedContentTypes }}
    {{- include "base.field" (list "includedContentTypes" $includedContentTypes "base.slice") }}
  {{- end }}

  {{- /* minResponseBodyBytes（integer, 可选）: 响应体要被压缩所需的最小字节数。 */ -}}
  {{- $_minResponseBodyBytesRaw := include "base.get" (list . "minResponseBodyBytes" (dict "allowEmpty" false)) | trim }}
  {{- if $_minResponseBodyBytesRaw }}
    {{- $_minResponseBodyBytesScalar := include "base.scalar" $_minResponseBodyBytesRaw | fromYaml }}
    {{- $_minResponseBodyBytesText := $_minResponseBodyBytesRaw }}
    {{- if mustRegexMatch $_const.TYPES.INT $_minResponseBodyBytesRaw }}
      {{- $_minResponseBodyBytesText = $_minResponseBodyBytesRaw }}

    {{- else if eq $_minResponseBodyBytesScalar.kind "string" }}
      {{- $_minResponseBodyBytesText = trim $_minResponseBodyBytesScalar.value }}

    {{- else if or (eq $_minResponseBodyBytesScalar.kind "int") (eq $_minResponseBodyBytesScalar.kind "int64") (eq $_minResponseBodyBytesScalar.kind "float64") }}
      {{- $_minResponseBodyBytesText = $_minResponseBodyBytesScalar.value }}

    {{- else if ne $_minResponseBodyBytesScalar.kind "invalid" }}
      {{- fail (printf "[traefik.definitions.compress] minResponseBodyBytes: must be integer type, got '%s'" $_minResponseBodyBytesScalar.kind) }}
    {{- end }}
    {{- if not (mustRegexMatch $_const.TYPES.INT $_minResponseBodyBytesText) }}
      {{- fail (printf "[traefik.definitions.compress] minResponseBodyBytes: must be integer type, got '%s'" $_minResponseBodyBytesText) }}
    {{- end }}
    {{- $minResponseBodyBytes := int (include "base.signedInt" $_minResponseBodyBytesText) }}
    {{- if lt $minResponseBodyBytes 0 }}
      {{- fail (printf "[traefik.definitions.compress] minResponseBodyBytes: minimum is 0, got '%d'" $minResponseBodyBytes) }}
    {{- end }}
    {{- $_ := include "base.int.range" (list $minResponseBodyBytes 0) }}
    {{- include "base.field" (list "minResponseBodyBytes" $minResponseBodyBytes "base.int") }}
  {{- end }}
{{- end }}
