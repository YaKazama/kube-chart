{{- /*
  渲染 TLSOptionSpec 字段片段。

  行为 (按 CRD schema 字段顺序):
    - alpnProtocols (string array, 可选): TLS 握手支持的应用层协议列表，按优先级排序。
    - cipherSuites (string array, 可选): 与后端服务器通信时使用的加密套件列表。
    - clientAuth (ClientAuth, 可选): 服务端 TLS 客户端认证策略。
    - curvePreferences (string array, 可选): 与后端服务器通信时提供的密钥交换（椭圆曲线）列表。
    - disableSessionTickets (boolean, 可选): 是否禁用通过 session ticket 恢复 TLS 会话。
    - maxVersion (string, 可选): 与后端服务器通信时使用的最高 TLS 版本。
    - minVersion (string, 可选): 与后端服务器通信时使用的最低 TLS 版本。
    - preferServerCipherSuites (boolean, 可选): 服务端是否优先选择自己支持的加密套件而非客户端的；设置 minVersion 或 maxVersion 时会自动启用。已弃用（见 Go issue 45430）。
    - sniStrict (boolean, 可选): 是否允许未携带 server_name 扩展的客户端连接。

  边界:
    - 只输出 TLSOption 的 Spec 字段片段，不输出 apiVersion、kind、metadata 与 status；未知字段忽略。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.tls.tlsOptionSpec] 前缀；委托 base.* 或 traefik.definitions.* 时保留其自身前缀。

  入参: TLSOptionSpec 的字段上下文 map（不包含 spec 外层键）。

  返回值: TLSOptionSpec 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.tls.tlsOptionSpec" (dict "alpnProtocols" (list "example")) }}
*/ -}}
{{- define "traefik.tls.tlsOptionSpec" -}}
  {{- /* alpnProtocols（string array, 可选）: TLS 握手支持的应用层协议列表，按优先级排序。 */ -}}
  {{- $_alpnProtocolsParsed := include "base.get" (list . "alpnProtocols") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_alpnProtocolsParsed) "true" }}
    {{- fail "[traefik.tls.tlsOptionSpec] alpnProtocols: must be array type" }}
  {{- end }}
  {{- $alpnProtocols := list }}
  {{- range $index, $_item := $_alpnProtocolsParsed }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail (printf "[traefik.tls.tlsOptionSpec] alpnProtocols[%d]: must be string type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
    {{- $alpnProtocols = mustAppend $alpnProtocols (trim $_item) }}
  {{- end }}
  {{- if $alpnProtocols }}
    {{- include "base.field" (list "alpnProtocols" $alpnProtocols "base.slice") }}
  {{- end }}

  {{- /* cipherSuites（string array, 可选）: 适用于 TLS 1.2 及以下版本的加密套件列表。 */ -}}
  {{- $_cipherSuitesParsed := include "base.get" (list . "cipherSuites") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_cipherSuitesParsed) "true" }}
    {{- fail "[traefik.tls.tlsOptionSpec] cipherSuites: must be array type" }}
  {{- end }}
  {{- $cipherSuites := list }}
  {{- range $index, $_item := $_cipherSuitesParsed }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail (printf "[traefik.tls.tlsOptionSpec] cipherSuites[%d]: must be string type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
    {{- $cipherSuites = mustAppend $cipherSuites (trim $_item) }}
  {{- end }}
  {{- if $cipherSuites }}
    {{- include "base.field" (list "cipherSuites" $cipherSuites "base.slice") }}
  {{- end }}

  {{- /* clientAuth（ClientAuth, 可选）: 服务端 TLS 客户端认证策略。 */ -}}
  {{- $_clientAuthRaw := include "base.get" (list . "clientAuth") | trim }}
  {{- if $_clientAuthRaw }}
    {{- $_clientAuthParsed := $_clientAuthRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_clientAuthParsed) "true" }}
      {{- fail "[traefik.tls.tlsOptionSpec] clientAuth: must be object type" }}
    {{- end }}
    {{- $_clientAuthRendered := include "traefik.definitions.clientAuth" $_clientAuthParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_clientAuthRendered) "true" }}
      {{- fail "[traefik.tls.tlsOptionSpec] clientAuth: traefik.definitions.clientAuth returned invalid YAML" }}
    {{- end }}
    {{- if $_clientAuthRendered }}
      {{- include "base.field" (list "clientAuth" $_clientAuthRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* curvePreferences（string array, 可选）: 首选的椭圆曲线列表。 */ -}}
  {{- $_curvePreferencesParsed := include "base.get" (list . "curvePreferences") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_curvePreferencesParsed) "true" }}
    {{- fail "[traefik.tls.tlsOptionSpec] curvePreferences: must be array type" }}
  {{- end }}
  {{- $curvePreferences := list }}
  {{- range $index, $_item := $_curvePreferencesParsed }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail (printf "[traefik.tls.tlsOptionSpec] curvePreferences[%d]: must be string type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
    {{- $curvePreferences = mustAppend $curvePreferences (trim $_item) }}
  {{- end }}
  {{- if $curvePreferences }}
    {{- include "base.field" (list "curvePreferences" $curvePreferences "base.slice") }}
  {{- end }}

  {{- /* disableSessionTickets（boolean, 可选）: 是否禁用通过 session ticket 恢复 TLS 会话。 */ -}}
  {{- $disableSessionTickets := include "base.scalar.bool" (include "base.get" (list . "disableSessionTickets") | trim) }}
  {{- if $disableSessionTickets }}
    {{- include "base.field" (list "disableSessionTickets" $disableSessionTickets "base.bool") }}
  {{- end }}

  {{- /* maxVersion（string, 可选）: Traefik 接受的最大 TLS 版本，可选值：VersionTLS10、VersionTLS11、VersionTLS12、VersionTLS13。 */ -}}
  {{- $maxVersion := include "base.string.normalize" (include "base.get" (list . "maxVersion")) | trim }}
  {{- if $maxVersion }}
    {{- include "base.field" (list "maxVersion" $maxVersion) }}
  {{- end }}

  {{- /* minVersion（string, 可选）: Traefik 接受的最小 TLS 版本，可选值：VersionTLS10、VersionTLS11、VersionTLS12、VersionTLS13。 */ -}}
  {{- $minVersion := include "base.string.normalize" (include "base.get" (list . "minVersion")) | trim }}
  {{- if $minVersion }}
    {{- include "base.field" (list "minVersion" $minVersion) }}
  {{- end }}

  {{- /* preferServerCipherSuites（boolean, 可选）: 服务端是否优先选择自己支持的加密套件而非客户端的；设置 minVersion 或 maxVersion 时会自动启用。已弃用（见 Go issue 45430）。 */ -}}
  {{- $preferServerCipherSuites := include "base.scalar.bool" (include "base.get" (list . "preferServerCipherSuites") | trim) }}
  {{- if $preferServerCipherSuites }}
    {{- include "base.field" (list "preferServerCipherSuites" $preferServerCipherSuites "base.bool") }}
  {{- end }}

  {{- /* sniStrict（boolean, 可选）: 是否允许未携带 server_name 扩展的客户端连接。 */ -}}
  {{- $sniStrict := include "base.scalar.bool" (include "base.get" (list . "sniStrict") | trim) }}
  {{- if $sniStrict }}
    {{- include "base.field" (list "sniStrict" $sniStrict "base.bool") }}
  {{- end }}
{{- end }}
