{{- /*
  渲染 DefaultGeneratedCert 字段片段。

  行为 (按 CRD schema 字段顺序):
    - domain (Domain, 可选): 默认证书的域名定义。
    - resolver (string, 可选): 用于签发默认证书的解析器名称。

  边界:
    - 只输出 DefaultGeneratedCert 的字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.definitions.defaultGeneratedCert] 前缀；委托 base.* 时保留其自身前缀。

  入参: DefaultGeneratedCert map。

  返回值: DefaultGeneratedCert 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.definitions.defaultGeneratedCert" (dict "domain" (dict "main" "example")) }}
*/ -}}
{{- define "traefik.definitions.defaultGeneratedCert" -}}
  {{- /* domain（Domain, 可选）: 默认证书的域名定义。 */ -}}
  {{- $_domainRaw := include "base.get" (list . "domain") | trim }}
  {{- if $_domainRaw }}
    {{- $_domainParsed := $_domainRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_domainParsed) "true" }}
      {{- fail "[traefik.definitions.defaultGeneratedCert] domain: must be object type" }}
    {{- end }}
    {{- $_domainRendered := include "traefik.definitions.domain" $_domainParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_domainRendered) "true" }}
      {{- fail "[traefik.definitions.defaultGeneratedCert] domain: traefik.definitions.domain returned invalid YAML" }}
    {{- end }}
    {{- if $_domainRendered }}
      {{- include "base.field" (list "domain" $_domainRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* resolver（string, 可选）: 用于签发默认证书的解析器名称。 */ -}}
  {{- $resolver := include "base.string.normalize" (include "base.get" (list . "resolver")) | trim }}
  {{- if $resolver }}
    {{- include "base.field" (list "resolver" $resolver) }}
  {{- end }}
{{- end }}
