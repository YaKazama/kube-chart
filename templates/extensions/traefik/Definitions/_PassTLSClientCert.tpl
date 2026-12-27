{{- /*
  渲染 PassTLSClientCert 字段片段。

  行为 (按 CRD schema 字段顺序):
    - info (info, 可选): 要加入 X-Forwarded-Tls-Client-Cert-Info 头的客户端证书具体信息。
    - pem (boolean, 可选): PEM 设置是否以证书内容填充 X-Forwarded-Tls-Client-Cert 头。

  边界:
    - 只输出 PassTLSClientCert 的字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.definitions.passTLSClientCert] 前缀；委托 base.* 时保留其自身前缀。

  入参: PassTLSClientCert map。

  返回值: PassTLSClientCert 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.definitions.passTLSClientCert" (dict "info" (dict "issuer" (dict "commonName" true))) }}
*/ -}}
{{- define "traefik.definitions.passTLSClientCert" -}}
  {{- /* info（info, 可选）: 要加入 X-Forwarded-Tls-Client-Cert-Info 头的客户端证书具体信息。 */ -}}
  {{- $_infoRaw := include "base.get" (list . "info") | trim }}
  {{- if $_infoRaw }}
    {{- $_infoParsed := $_infoRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_infoParsed) "true" }}
      {{- fail "[traefik.definitions.passTLSClientCert] info: must be object type" }}
    {{- end }}
    {{- $_infoRendered := include "traefik.definitions.info" $_infoParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_infoRendered) "true" }}
      {{- fail "[traefik.definitions.passTLSClientCert] info: traefik.definitions.info returned invalid YAML" }}
    {{- end }}
    {{- if $_infoRendered }}
      {{- include "base.field" (list "info" $_infoRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* pem（boolean, 可选）: PEM 设置是否以证书内容填充 X-Forwarded-Tls-Client-Cert 头。 */ -}}
  {{- $pem := include "base.scalar.bool" (include "base.get" (list . "pem") | trim) }}
  {{- if $pem }}
    {{- include "base.field" (list "pem" $pem "base.bool") }}
  {{- end }}
{{- end }}
