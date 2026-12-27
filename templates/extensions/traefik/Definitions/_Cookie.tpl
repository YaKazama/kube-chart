{{- /*
  渲染 Cookie 字段片段。

  行为 (按 CRD schema 字段顺序):
    - domain (string, 可选): Cookie 发送的目标主机。
    - httpOnly (boolean, 可选): HTTPOnly 决定 Cookie 是否禁止客户端 API（如 JavaScript）访问。
    - maxAge (integer, 可选): Cookie 过期秒数；负值表示立即过期，0 表示永不过期。
    - name (string, 可选): Cookie 名称。
    - path (string, 可选): 请求 URL 中必须存在的路径前缀，满足时才发送 Cookie 头；未设置时对该域名的所有请求都会发送。
    - sameSite (string, 可选): SameSite 策略。
    - secure (boolean, 可选): Secure 决定 Cookie 是否仅在加密连接（HTTPS）上传输。

  边界:
    - 只输出 Cookie 的字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.definitions.cookie] 前缀；委托 base.* 时保留其自身前缀。

  入参: Cookie map。

  返回值: Cookie 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.definitions.cookie" (dict "domain" "example") }}
*/ -}}
{{- define "traefik.definitions.cookie" -}}
  {{- $_const := include "base.env" "" | fromYaml }}

  {{- /* domain（string, 可选）: Cookie 发送的目标主机。 */ -}}
  {{- $domain := include "base.string.normalize" (include "base.get" (list . "domain")) | trim }}
  {{- if $domain }}
    {{- include "base.field" (list "domain" $domain) }}
  {{- end }}

  {{- /* httpOnly（boolean, 可选）: HTTPOnly 决定 Cookie 是否禁止客户端 API（如 JavaScript）访问。 */ -}}
  {{- $httpOnly := include "base.scalar.bool" (include "base.get" (list . "httpOnly") | trim) }}
  {{- if $httpOnly }}
    {{- include "base.field" (list "httpOnly" $httpOnly "base.bool") }}
  {{- end }}

  {{- /* maxAge（integer, 可选）: Cookie 过期秒数；负值表示立即过期，0 表示永不过期。 */ -}}
  {{- $_maxAgeRaw := include "base.get" (list . "maxAge" (dict "allowEmpty" false)) | trim }}
  {{- if $_maxAgeRaw }}
    {{- $_maxAgeScalar := include "base.scalar" $_maxAgeRaw | fromYaml }}
    {{- $_maxAgeText := $_maxAgeRaw }}
    {{- if mustRegexMatch $_const.TYPES.INT $_maxAgeRaw }}
      {{- $_maxAgeText = $_maxAgeRaw }}

    {{- else if eq $_maxAgeScalar.kind "string" }}
      {{- $_maxAgeText = trim $_maxAgeScalar.value }}

    {{- else if or (eq $_maxAgeScalar.kind "int") (eq $_maxAgeScalar.kind "int64") (eq $_maxAgeScalar.kind "float64") }}
      {{- $_maxAgeText = $_maxAgeScalar.value }}

    {{- else if ne $_maxAgeScalar.kind "invalid" }}
      {{- fail (printf "[traefik.definitions.cookie] maxAge: must be integer type, got '%s'" $_maxAgeScalar.kind) }}
    {{- end }}
    {{- if not (mustRegexMatch $_const.TYPES.INT $_maxAgeText) }}
      {{- fail (printf "[traefik.definitions.cookie] maxAge: must be integer type, got '%s'" $_maxAgeText) }}
    {{- end }}
    {{- $maxAge := int (include "base.signedInt" $_maxAgeText) }}
    {{- include "base.field" (list "maxAge" $maxAge "base.int") }}
  {{- end }}

  {{- /* name（string, 可选）: Cookie 名称。 */ -}}
  {{- $name := include "base.string.normalize" (include "base.get" (list . "name")) | trim }}
  {{- if $name }}
    {{- include "base.field" (list "name" $name) }}
  {{- end }}

  {{- /* path（string, 可选）: 请求 URL 中必须存在的路径前缀，满足时才发送 Cookie 头；未设置时对该域名的所有请求都会发送。 */ -}}
  {{- $path := include "base.string.normalize" (include "base.get" (list . "path")) | trim }}
  {{- if $path }}
    {{- include "base.field" (list "path" $path) }}
  {{- end }}

  {{- /* sameSite（string, 可选）: SameSite 策略。 */ -}}
  {{- $sameSiteAllows := list "none" "lax" "strict" }}
  {{- $sameSite := include "base.string.normalize" (include "base.get" (list . "sameSite")) | trim }}
  {{- if $sameSite }}
    {{- $sameSite = include "base.string.enum" (list $sameSite $sameSiteAllows) }}
    {{- include "base.field" (list "sameSite" $sameSite "" $sameSiteAllows) }}
  {{- end }}

  {{- /* secure（boolean, 可选）: Secure 决定 Cookie 是否仅在加密连接（HTTPS）上传输。 */ -}}
  {{- $secure := include "base.scalar.bool" (include "base.get" (list . "secure") | trim) }}
  {{- if $secure }}
    {{- include "base.field" (list "secure" $secure "base.bool") }}
  {{- end }}
{{- end }}
