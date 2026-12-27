{{- /*
  渲染 TLS 字段片段。

  行为 (按 CRD schema 字段顺序):
    - certResolver (string, 可选): 要使用的证书解析器名称；证书解析器需在静态配置中定义。
    - domains (Domain array, 可选): 用于签发证书的域名列表。
    - options (Options, 可选): 所引用 TLSOption 的名称，用于指定 TLS 连接参数；未定义时使用 `default` TLSOption。
    - passthrough (boolean, 可选): 是否为 TLS 路由器终止 TLS 连接。
    - secretName (string, 可选): 所引用 Kubernetes Secret 的名称，用于指定证书。
    - store (Store, 可选): 保存证书所用 TLSStore 的引用；仅支持 `default` TLSStore。

  边界:
    - 只输出 TLS 的字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.definitions.ingressRouteTCPTLS] 前缀；委托 base.* 时保留其自身前缀。

  入参: TLS map。

  返回值: TLS 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.definitions.ingressRouteTCPTLS" (dict "certResolver" "example") }}
*/ -}}
{{- define "traefik.definitions.ingressRouteTCPTLS" -}}
  {{- /* certResolver（string, 可选）: 要使用的证书解析器名称；证书解析器需在静态配置中定义。 */ -}}
  {{- $certResolver := include "base.string.normalize" (include "base.get" (list . "certResolver")) | trim }}
  {{- if $certResolver }}
    {{- include "base.field" (list "certResolver" $certResolver) }}
  {{- end }}

  {{- /* domains（Domain array, 可选）: 用于签发证书的域名列表。 */ -}}
  {{- $_domainsParsed := include "base.get" (list . "domains") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_domainsParsed) "true" }}
    {{- fail "[traefik.definitions.ingressRouteTCPTLS] domains: must be array type" }}
  {{- end }}
  {{- $domains := list }}
  {{- range $index, $_item := $_domainsParsed }}
    {{- if kindIs "map" $_item }}
      {{- $_rendered := include "traefik.definitions.domain" $_item | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
        {{- fail (printf "[traefik.definitions.ingressRouteTCPTLS] domains[%d]: traefik.definitions.domain returned invalid YAML" $index) }}
      {{- end }}
      {{- if $_rendered }}
        {{- $domains = mustAppend $domains $_rendered }}
      {{- end }}

    {{- else if not (kindIs "invalid" $_item) }}
      {{- fail (printf "[traefik.definitions.ingressRouteTCPTLS] domains[%d]: must be object type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
  {{- end }}
  {{- if $domains }}
    {{- include "base.field" (list "domains" $domains "base.slice") }}
  {{- end }}

  {{- /* options（Options, 可选）: 所引用 TLSOption 的名称，用于指定 TLS 连接参数；未定义时使用 `default` TLSOption。 */ -}}
  {{- $_optionsRaw := include "base.get" (list . "options") | trim }}
  {{- if $_optionsRaw }}
    {{- $_optionsParsed := $_optionsRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_optionsParsed) "true" }}
      {{- fail "[traefik.definitions.ingressRouteTCPTLS] options: must be object type" }}
    {{- end }}
    {{- $_optionsRendered := include "traefik.definitions.options" $_optionsParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_optionsRendered) "true" }}
      {{- fail "[traefik.definitions.ingressRouteTCPTLS] options: traefik.definitions.options returned invalid YAML" }}
    {{- end }}
    {{- if $_optionsRendered }}
      {{- include "base.field" (list "options" $_optionsRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* passthrough（boolean, 可选）: 是否为 TLS 路由器终止 TLS 连接。 */ -}}
  {{- $passthrough := include "base.scalar.bool" (include "base.get" (list . "passthrough") | trim) }}
  {{- if $passthrough }}
    {{- include "base.field" (list "passthrough" $passthrough "base.bool") }}
  {{- end }}

  {{- /* secretName（string, 可选）: 所引用 Kubernetes Secret 的名称，用于指定证书。 */ -}}
  {{- $secretName := include "base.string.normalize" (include "base.get" (list . "secretName")) | trim }}
  {{- if $secretName }}
    {{- include "base.field" (list "secretName" $secretName) }}
  {{- end }}

  {{- /* store（Store, 可选）: 保存证书所用 TLSStore 的引用；仅支持 `default` TLSStore。 */ -}}
  {{- $_storeRaw := include "base.get" (list . "store") | trim }}
  {{- if $_storeRaw }}
    {{- $_storeParsed := $_storeRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_storeParsed) "true" }}
      {{- fail "[traefik.definitions.ingressRouteTCPTLS] store: must be object type" }}
    {{- end }}
    {{- $_storeRendered := include "traefik.definitions.store" $_storeParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_storeRendered) "true" }}
      {{- fail "[traefik.definitions.ingressRouteTCPTLS] store: traefik.definitions.store returned invalid YAML" }}
    {{- end }}
    {{- if $_storeRendered }}
      {{- include "base.field" (list "store" $_storeRendered "base.map") }}
    {{- end }}
  {{- end }}
{{- end }}
