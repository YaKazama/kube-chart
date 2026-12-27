{{- /*
  渲染 TLS 字段片段。

  行为 (按 CRD schema 字段顺序):
    - caOptional (boolean, 可选): 已弃用：TLS 客户端认证属于服务端选项（见 Go crypto/tls 源码）。
    - caSecret (string, 可选): 用于校验服务端证书的 CA 所引用的 Kubernetes Secret 名称；CA 证书取自键 `tls.ca` 或 `ca.crt`。
    - certSecret (string, 可选): 客户端证书所引用的 Kubernetes Secret 名称；客户端证书取自键 `tls.crt` 与 `tls.key`。
    - insecureSkipVerify (boolean, 可选): 是否跳过服务端证书校验。

  边界:
    - 只输出 TLS 的字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.definitions.forwardAuthTLS] 前缀；委托 base.* 时保留其自身前缀。

  入参: TLS map。

  返回值: TLS 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.definitions.forwardAuthTLS" (dict "caOptional" true) }}
*/ -}}
{{- define "traefik.definitions.forwardAuthTLS" -}}
  {{- /* caOptional（boolean, 可选）: 已弃用：TLS 客户端认证属于服务端选项（见 Go crypto/tls 源码）。 */ -}}
  {{- $caOptional := include "base.scalar.bool" (include "base.get" (list . "caOptional") | trim) }}
  {{- if $caOptional }}
    {{- include "base.field" (list "caOptional" $caOptional "base.bool") }}
  {{- end }}

  {{- /* caSecret（string, 可选）: 用于校验服务端证书的 CA 所引用的 Kubernetes Secret 名称；CA 证书取自键 `tls.ca` 或 `ca.crt`。 */ -}}
  {{- $caSecret := include "base.string.normalize" (include "base.get" (list . "caSecret")) | trim }}
  {{- if $caSecret }}
    {{- include "base.field" (list "caSecret" $caSecret) }}
  {{- end }}

  {{- /* certSecret（string, 可选）: 客户端证书所引用的 Kubernetes Secret 名称；客户端证书取自键 `tls.crt` 与 `tls.key`。 */ -}}
  {{- $certSecret := include "base.string.normalize" (include "base.get" (list . "certSecret")) | trim }}
  {{- if $certSecret }}
    {{- include "base.field" (list "certSecret" $certSecret) }}
  {{- end }}

  {{- /* insecureSkipVerify（boolean, 可选）: 是否跳过服务端证书校验。 */ -}}
  {{- $insecureSkipVerify := include "base.scalar.bool" (include "base.get" (list . "insecureSkipVerify") | trim) }}
  {{- if $insecureSkipVerify }}
    {{- include "base.field" (list "insecureSkipVerify" $insecureSkipVerify "base.bool") }}
  {{- end }}
{{- end }}
