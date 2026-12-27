{{- /*
  渲染 ErrorPage 字段片段。

  行为 (按 CRD schema 字段顺序):
    - errorRequestHeaders (string array, 可选): 转发到错误页服务的请求头列表。未设置（ nil）时转发全部原始请求头；设为空数组则不转发任何头；列出具体头则只转发这些。
    - query (string, 可选): 错误页 URL（由 service 承载），可用 `{status}` 插入状态码、`{originalStatus}` 插入上游状态码、`{url}` 插 入转义后的请求 URL。
    - service (Service, 可选): 承载错误页的 Kubernetes Service 引用。
    - status (string array, 可选): 触发错误页的状态码或状态码区间：单个数字（ 500）、逗号分隔的多个数字（500,502）、以短横线表示区间（500-599），或两者组合（404,418,500-599）。
    - statusRewrites (object, 可选): 把原始错误状态码改写为指定状态码的映射，例如 `"418": 404` 或 `"410-418": 404`。

  边界:
    - 只输出 ErrorPage 的字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.definitions.errorPage] 前缀；委托 base.* 时保留其自身前缀。

  入参: ErrorPage map。

  返回值: ErrorPage 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.definitions.errorPage" (dict "errorRequestHeaders" (list "example")) }}
*/ -}}
{{- define "traefik.definitions.errorPage" -}}
  {{- $_const := include "base.env" "" | fromYaml }}

  {{- /* errorRequestHeaders（string array, 可选）: 转发到错误页服务的请求头列表。未设置（ nil）时转发全部原始请求头；设为空数组则不转发任何头；列出具体头则只转发这些。 */ -}}
  {{- $_errorRequestHeadersParsed := include "base.get" (list . "errorRequestHeaders") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_errorRequestHeadersParsed) "true" }}
    {{- fail "[traefik.definitions.errorPage] errorRequestHeaders: must be array type" }}
  {{- end }}
  {{- $errorRequestHeaders := list }}
  {{- range $index, $_item := $_errorRequestHeadersParsed }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail (printf "[traefik.definitions.errorPage] errorRequestHeaders[%d]: must be string type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
    {{- $errorRequestHeaders = mustAppend $errorRequestHeaders (trim $_item) }}
  {{- end }}
  {{- if $errorRequestHeaders }}
    {{- include "base.field" (list "errorRequestHeaders" $errorRequestHeaders "base.slice") }}
  {{- end }}

  {{- /* query（string, 可选）: 错误页 URL（由 service 承载），可用 `{status}` 插入状态码、`{originalStatus}` 插入上游状态码、`{url}` 插 入转义后的请求 URL。 */ -}}
  {{- $query := include "base.string.normalize" (include "base.get" (list . "query")) | trim }}
  {{- if $query }}
    {{- include "base.field" (list "query" $query) }}
  {{- end }}

  {{- /* service（Service, 可选）: 承载错误页的 Kubernetes Service 引用。 */ -}}
  {{- $_serviceRaw := include "base.get" (list . "service") | trim }}
  {{- if $_serviceRaw }}
    {{- $_serviceParsed := $_serviceRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_serviceParsed) "true" }}
      {{- fail "[traefik.definitions.errorPage] service: must be object type" }}
    {{- end }}
    {{- $_serviceRendered := include "traefik.definitions.service" $_serviceParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_serviceRendered) "true" }}
      {{- fail "[traefik.definitions.errorPage] service: traefik.definitions.service returned invalid YAML" }}
    {{- end }}
    {{- if $_serviceRendered }}
      {{- include "base.field" (list "service" $_serviceRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* status（string array, 可选）: 触发错误页的状态码或状态码区间：单个数字（ 500）、逗号分隔的多个数字（500,502）、以短横线表示区间（500-599），或两者组合（404,418,500-599）。 */ -}}
  {{- $_statusParsed := include "base.get" (list . "status") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_statusParsed) "true" }}
    {{- fail "[traefik.definitions.errorPage] status: must be array type" }}
  {{- end }}
  {{- $status := list }}
  {{- range $index, $_item := $_statusParsed }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail (printf "[traefik.definitions.errorPage] status[%d]: must be string type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
    {{- $_value := trim $_item }}
    {{- if not (mustRegexMatch $_const.TRAEFIK.STATUS $_value) }}
      {{- fail (printf "[traefik.definitions.errorPage] status[%d]: '%s' does not match status pattern (%s)" $index $_value $_const.TRAEFIK.STATUS) }}
    {{- end }}
    {{- $status = mustAppend $status $_value }}
  {{- end }}
  {{- if $status }}
    {{- include "base.field" (list "status" $status "base.slice") }}
  {{- end }}

  {{- /* statusRewrites（object, 可选）: 把原始错误状态码改写为指定状态码的映射，例如 `"418": 404` 或 `"410-418": 404`。 */ -}}
  {{- $_statusRewritesParsed := include "base.get" (list . "statusRewrites") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_statusRewritesParsed) "true" }}
    {{- fail "[traefik.definitions.errorPage] statusRewrites: must be object type" }}
  {{- end }}
  {{- range $_key, $_value := $_statusRewritesParsed }}
    {{- if not (or (kindIs "int" $_value) (kindIs "int64" $_value) (and (kindIs "float64" $_value) (eq $_value (floor $_value)))) }}
      {{- fail (printf "[traefik.definitions.errorPage] statusRewrites.%s: must be integer type, got '%s'" $_key (kindOf $_value)) }}
    {{- end }}
  {{- end }}
  {{- if $_statusRewritesParsed }}
    {{- include "base.field" (list "statusRewrites" $_statusRewritesParsed "base.map") }}
  {{- end }}
{{- end }}
