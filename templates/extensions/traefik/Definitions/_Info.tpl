{{- /*
  渲染 info 字段片段。

  行为 (按 CRD schema 字段顺序):
    - issuer (Issuer, 可选): 要加入 X-Forwarded-Tls-Client-Cert-Info 头的客户端证书 issuer 信息。
    - notAfter (boolean, 可选): 是否加入 Validity 部分中的 Not After 信息。
    - notBefore (boolean, 可选): 是否加入 Validity 部分中的 Not Before 信息。
    - sans (boolean, 可选): 是否从 Subject Alternative Name 部分加入主体备用名称信息。
    - serialNumber (boolean, 可选): 是否加入客户端 serialNumber 信息。
    - subject (Subject, 可选): 要加入 X-Forwarded-Tls-Client-Cert-Info 头的客户端证书 subject 信息。

  边界:
    - 只输出 info 的字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.definitions.info] 前缀；委托 base.* 时保留其自身前缀。

  入参: info map。

  返回值: info 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.definitions.info" (dict "issuer" (dict "commonName" true)) }}
*/ -}}
{{- define "traefik.definitions.info" -}}
  {{- /* issuer（Issuer, 可选）: 要加入 X-Forwarded-Tls-Client-Cert-Info 头的客户端证书 issuer 信息。 */ -}}
  {{- $_issuerRaw := include "base.get" (list . "issuer") | trim }}
  {{- if $_issuerRaw }}
    {{- $_issuerParsed := $_issuerRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_issuerParsed) "true" }}
      {{- fail "[traefik.definitions.info] issuer: must be object type" }}
    {{- end }}
    {{- $_issuerRendered := include "traefik.definitions.issuer" $_issuerParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_issuerRendered) "true" }}
      {{- fail "[traefik.definitions.info] issuer: traefik.definitions.issuer returned invalid YAML" }}
    {{- end }}
    {{- if $_issuerRendered }}
      {{- include "base.field" (list "issuer" $_issuerRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* notAfter（boolean, 可选）: 是否加入 Validity 部分中的 Not After 信息。 */ -}}
  {{- $notAfter := include "base.scalar.bool" (include "base.get" (list . "notAfter") | trim) }}
  {{- if $notAfter }}
    {{- include "base.field" (list "notAfter" $notAfter "base.bool") }}
  {{- end }}

  {{- /* notBefore（boolean, 可选）: 是否加入 Validity 部分中的 Not Before 信息。 */ -}}
  {{- $notBefore := include "base.scalar.bool" (include "base.get" (list . "notBefore") | trim) }}
  {{- if $notBefore }}
    {{- include "base.field" (list "notBefore" $notBefore "base.bool") }}
  {{- end }}

  {{- /* sans（boolean, 可选）: 是否从 Subject Alternative Name 部分加入主体备用名称信息。 */ -}}
  {{- $sans := include "base.scalar.bool" (include "base.get" (list . "sans") | trim) }}
  {{- if $sans }}
    {{- include "base.field" (list "sans" $sans "base.bool") }}
  {{- end }}

  {{- /* serialNumber（boolean, 可选）: 是否加入客户端 serialNumber 信息。 */ -}}
  {{- $serialNumber := include "base.scalar.bool" (include "base.get" (list . "serialNumber") | trim) }}
  {{- if $serialNumber }}
    {{- include "base.field" (list "serialNumber" $serialNumber "base.bool") }}
  {{- end }}

  {{- /* subject（Subject, 可选）: 要加入 X-Forwarded-Tls-Client-Cert-Info 头的客户端证书 subject 信息。 */ -}}
  {{- $_subjectRaw := include "base.get" (list . "subject") | trim }}
  {{- if $_subjectRaw }}
    {{- $_subjectParsed := $_subjectRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_subjectParsed) "true" }}
      {{- fail "[traefik.definitions.info] subject: must be object type" }}
    {{- end }}
    {{- $_subjectRendered := include "traefik.definitions.subject" $_subjectParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_subjectRendered) "true" }}
      {{- fail "[traefik.definitions.info] subject: traefik.definitions.subject returned invalid YAML" }}
    {{- end }}
    {{- if $_subjectRendered }}
      {{- include "base.field" (list "subject" $_subjectRendered "base.map") }}
    {{- end }}
  {{- end }}
{{- end }}
