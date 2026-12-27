{{- /*
  渲染 BasicAuth 字段片段。

  行为 (按 CRD schema 字段顺序):
    - headerField (string, 可选): 存放已认证用户的请求头字段名。
    - realm (string, 可选): 领域（realm），用于把服务器上受保护的资源划分成各自独立的保护空间，各自拥有认证方案。
    - removeHeader (boolean, 可选): removeHeader 设为 true 时，在转发到服务前移除 authorization 头。
    - secret (string, 可选): 保存用户凭据的 Kubernetes Secret 名称。

  边界:
    - 只输出 BasicAuth 的字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.definitions.basicAuth] 前缀；委托 base.* 时保留其自身前缀。

  入参: BasicAuth map。

  返回值: BasicAuth 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.definitions.basicAuth" (dict "headerField" "example") }}
*/ -}}
{{- define "traefik.definitions.basicAuth" -}}
  {{- /* headerField（string, 可选）: 存放已认证用户的请求头字段名。 */ -}}
  {{- $headerField := include "base.string.normalize" (include "base.get" (list . "headerField")) | trim }}
  {{- if $headerField }}
    {{- include "base.field" (list "headerField" $headerField) }}
  {{- end }}

  {{- /* realm（string, 可选）: 领域（realm），用于把服务器上受保护的资源划分成各自独立的保护空间，各自拥有认证方案。 */ -}}
  {{- $realm := include "base.string.normalize" (include "base.get" (list . "realm")) | trim }}
  {{- if $realm }}
    {{- include "base.field" (list "realm" $realm) }}
  {{- end }}

  {{- /* removeHeader（boolean, 可选）: removeHeader 设为 true 时，在转发到服务前移除 authorization 头。 */ -}}
  {{- $removeHeader := include "base.scalar.bool" (include "base.get" (list . "removeHeader") | trim) }}
  {{- if $removeHeader }}
    {{- include "base.field" (list "removeHeader" $removeHeader "base.bool") }}
  {{- end }}

  {{- /* secret（string, 可选）: 保存用户凭据的 Kubernetes Secret 名称。 */ -}}
  {{- $secret := include "base.string.normalize" (include "base.get" (list . "secret")) | trim }}
  {{- if $secret }}
    {{- include "base.field" (list "secret" $secret) }}
  {{- end }}
{{- end }}
