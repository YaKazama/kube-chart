{{- /*
  渲染 TLSStoreSpec 字段片段。

  行为 (按 CRD schema 字段顺序):
    - certificates (Certificate array, 可选): 加入存储的证书列表，每项为一个 Secret 名称，其保存一对 key/certificate。
    - defaultCertificate (DefaultCertificate, 可选): 默认证书配置。
    - defaultGeneratedCert (DefaultGeneratedCert, 可选): 默认生成的证书配置。

  边界:
    - 只输出 TLSStore 的 Spec 字段片段，不输出 apiVersion、kind、metadata 与 status；未知字段忽略。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.tls.tlsStoreSpec] 前缀；委托 base.* 或 traefik.definitions.* 时保留其自身前缀。

  入参: TLSStoreSpec 的字段上下文 map（不包含 spec 外层键）。

  返回值: TLSStoreSpec 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.tls.tlsStoreSpec" (dict "certificates" (list (dict "secretName" "example"))) }}
*/ -}}
{{- define "traefik.tls.tlsStoreSpec" -}}
  {{- /* certificates（Certificate array, 可选）: 加入存储的证书列表，每项为一个 Secret 名称，其保存一对 key/certificate。 */ -}}
  {{- $_certificatesParsed := include "base.get" (list . "certificates") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_certificatesParsed) "true" }}
    {{- fail "[traefik.tls.tlsStoreSpec] certificates: must be array type" }}
  {{- end }}
  {{- $certificates := list }}
  {{- range $index, $_item := $_certificatesParsed }}
    {{- if kindIs "map" $_item }}
      {{- $_rendered := include "traefik.definitions.certificate" $_item | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
        {{- fail (printf "[traefik.tls.tlsStoreSpec] certificates[%d]: traefik.definitions.certificate returned invalid YAML" $index) }}
      {{- end }}
      {{- if $_rendered }}
        {{- $certificates = mustAppend $certificates $_rendered }}
      {{- end }}

    {{- else if not (kindIs "invalid" $_item) }}
      {{- fail (printf "[traefik.tls.tlsStoreSpec] certificates[%d]: must be object type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
  {{- end }}
  {{- if $certificates }}
    {{- include "base.field" (list "certificates" $certificates "base.slice") }}
  {{- end }}

  {{- /* defaultCertificate（DefaultCertificate, 可选）: 默认证书配置。 */ -}}
  {{- $_defaultCertificateRaw := include "base.get" (list . "defaultCertificate") | trim }}
  {{- if $_defaultCertificateRaw }}
    {{- $_defaultCertificateParsed := $_defaultCertificateRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_defaultCertificateParsed) "true" }}
      {{- fail "[traefik.tls.tlsStoreSpec] defaultCertificate: must be object type" }}
    {{- end }}
    {{- $_defaultCertificateRendered := include "traefik.definitions.defaultCertificate" $_defaultCertificateParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_defaultCertificateRendered) "true" }}
      {{- fail "[traefik.tls.tlsStoreSpec] defaultCertificate: traefik.definitions.defaultCertificate returned invalid YAML" }}
    {{- end }}
    {{- if $_defaultCertificateRendered }}
      {{- include "base.field" (list "defaultCertificate" $_defaultCertificateRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* defaultGeneratedCert（DefaultGeneratedCert, 可选）: 默认生成的证书配置。 */ -}}
  {{- $_defaultGeneratedCertRaw := include "base.get" (list . "defaultGeneratedCert") | trim }}
  {{- if $_defaultGeneratedCertRaw }}
    {{- $_defaultGeneratedCertParsed := $_defaultGeneratedCertRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_defaultGeneratedCertParsed) "true" }}
      {{- fail "[traefik.tls.tlsStoreSpec] defaultGeneratedCert: must be object type" }}
    {{- end }}
    {{- $_defaultGeneratedCertRendered := include "traefik.definitions.defaultGeneratedCert" $_defaultGeneratedCertParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_defaultGeneratedCertRendered) "true" }}
      {{- fail "[traefik.tls.tlsStoreSpec] defaultGeneratedCert: traefik.definitions.defaultGeneratedCert returned invalid YAML" }}
    {{- end }}
    {{- if $_defaultGeneratedCertRendered }}
      {{- include "base.field" (list "defaultGeneratedCert" $_defaultGeneratedCertRendered "base.map") }}
    {{- end }}
  {{- end }}
{{- end }}
