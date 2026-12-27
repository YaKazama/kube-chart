{{- /*
  渲染 ServersTransportTCPSpec 字段片段。

  行为 (按 CRD schema 字段顺序):
    - dialKeepAlive (integer 或 string, 可选): 活跃网络连接的 keep-alive 探测间隔。为 0 且协议与操作系统支持时使用默认值（当前 15 秒）；为负值时禁用探 测；协议或系统不支持时忽略该字段。
    - dialTimeout (integer 或 string, 可选): 建立新连接的超时时间，默认 5 秒。
    - proxyProtocol (ProxyProtocol, 可选): PROXY protocol 配置。已弃用：未来 API 版本不再支持，请改用 serversTransport 配置 ProxyProtocol。
    - terminationDelay (integer 或 string, 可选): 对端关闭写能力后，代理等待关闭读能力从而完全终止连接的截止时间。单位为毫秒，默认 100；负值表示无限期（读能力永不关闭）。已弃用：未来 API 版本不再支持，请改用 ServersTransport 配置 terminationDelay。
    - tls (TLS, 可选): TLS 配置。

  边界:
    - 只输出 ServersTransportTCP 的 Spec 字段片段，不输出 apiVersion、kind、metadata 与 status；未知字段忽略。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.tcp.serversTransportTCPSpec] 前缀；委托 base.* 或 traefik.definitions.* 时保留其自身前缀。

  入参: ServersTransportTCPSpec 的字段上下文 map（不包含 spec 外层键）。

  返回值: ServersTransportTCPSpec 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.tcp.serversTransportTCPSpec" (dict "dialKeepAlive" "1m30s") }}
*/ -}}
{{- define "traefik.tcp.serversTransportTCPSpec" -}}
  {{- $_const := include "base.env" "" | fromYaml }}

  {{- /* dialKeepAlive（integer 或 string, 可选）: 活跃网络连接的 keep-alive 探测间隔。为 0 且协议与操作系统支持时使用默认值（当前 15 秒）；为负值时禁用探 测；协议或系统不支持时忽略该字段。 */ -}}
  {{- $_dialKeepAliveRaw := include "base.get" (list . "dialKeepAlive" (dict "allowEmpty" false)) | trim }}
  {{- if $_dialKeepAliveRaw }}
    {{- $_dialKeepAliveScalar := include "base.scalar" $_dialKeepAliveRaw | fromYaml }}
    {{- if or (eq $_dialKeepAliveScalar.kind "int") (eq $_dialKeepAliveScalar.kind "int64") }}
      {{- include "base.field" (list "dialKeepAlive" (int (include "base.signedInt" $_dialKeepAliveScalar.value)) "base.int") }}

    {{- else if and (eq $_dialKeepAliveScalar.kind "float64") (mustRegexMatch $_const.TYPES.INT $_dialKeepAliveScalar.value) }}
      {{- include "base.field" (list "dialKeepAlive" (int (include "base.signedInt" $_dialKeepAliveScalar.value)) "base.int") }}

    {{- else if eq $_dialKeepAliveScalar.kind "string" }}
      {{- $dialKeepAlive := trim $_dialKeepAliveScalar.value }}
      {{- if $dialKeepAlive }}
        {{- if not (mustRegexMatch $_const.TRAEFIK.DURATION $dialKeepAlive) }}
          {{- fail (printf "[traefik.tcp.serversTransportTCPSpec] dialKeepAlive: must match duration pattern (%s), got '%s'" $_const.TRAEFIK.DURATION $dialKeepAlive) }}
        {{- end }}
        {{- if mustRegexMatch $_const.TYPES.INT $dialKeepAlive }}
          {{- include "base.field" (list "dialKeepAlive" $dialKeepAlive "quote") }}

        {{- else }}
          {{- include "base.field" (list "dialKeepAlive" $dialKeepAlive) }}
        {{- end }}
      {{- end }}

    {{- else }}
      {{- fail (printf "[traefik.tcp.serversTransportTCPSpec] dialKeepAlive: must be integer or string type, got '%s'" $_dialKeepAliveScalar.kind) }}
    {{- end }}
  {{- end }}

  {{- /* dialTimeout（integer 或 string, 可选）: 建立到后端服务器的连接的最长等待时间。 */ -}}
  {{- $_dialTimeoutRaw := include "base.get" (list . "dialTimeout" (dict "allowEmpty" false)) | trim }}
  {{- if $_dialTimeoutRaw }}
    {{- $_dialTimeoutScalar := include "base.scalar" $_dialTimeoutRaw | fromYaml }}
    {{- if or (eq $_dialTimeoutScalar.kind "int") (eq $_dialTimeoutScalar.kind "int64") }}
      {{- include "base.field" (list "dialTimeout" (int (include "base.signedInt" $_dialTimeoutScalar.value)) "base.int") }}

    {{- else if and (eq $_dialTimeoutScalar.kind "float64") (mustRegexMatch $_const.TYPES.INT $_dialTimeoutScalar.value) }}
      {{- include "base.field" (list "dialTimeout" (int (include "base.signedInt" $_dialTimeoutScalar.value)) "base.int") }}

    {{- else if eq $_dialTimeoutScalar.kind "string" }}
      {{- $dialTimeout := trim $_dialTimeoutScalar.value }}
      {{- if $dialTimeout }}
        {{- if not (mustRegexMatch $_const.TRAEFIK.DURATION $dialTimeout) }}
          {{- fail (printf "[traefik.tcp.serversTransportTCPSpec] dialTimeout: must match duration pattern (%s), got '%s'" $_const.TRAEFIK.DURATION $dialTimeout) }}
        {{- end }}
        {{- if mustRegexMatch $_const.TYPES.INT $dialTimeout }}
          {{- include "base.field" (list "dialTimeout" $dialTimeout "quote") }}

        {{- else }}
          {{- include "base.field" (list "dialTimeout" $dialTimeout) }}
        {{- end }}
      {{- end }}

    {{- else }}
      {{- fail (printf "[traefik.tcp.serversTransportTCPSpec] dialTimeout: must be integer or string type, got '%s'" $_dialTimeoutScalar.kind) }}
    {{- end }}
  {{- end }}

  {{- /* proxyProtocol（ProxyProtocol, 可选）: PROXY Protocol 配置。 */ -}}
  {{- $_proxyProtocolRaw := include "base.get" (list . "proxyProtocol") | trim }}
  {{- if $_proxyProtocolRaw }}
    {{- $_proxyProtocolParsed := $_proxyProtocolRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_proxyProtocolParsed) "true" }}
      {{- fail "[traefik.tcp.serversTransportTCPSpec] proxyProtocol: must be object type" }}
    {{- end }}
    {{- $_proxyProtocolRendered := include "traefik.definitions.proxyProtocol" $_proxyProtocolParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_proxyProtocolRendered) "true" }}
      {{- fail "[traefik.tcp.serversTransportTCPSpec] proxyProtocol: traefik.definitions.proxyProtocol returned invalid YAML" }}
    {{- end }}
    {{- if $_proxyProtocolRendered }}
      {{- include "base.field" (list "proxyProtocol" $_proxyProtocolRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* terminationDelay（integer 或 string, 可选）: 一端关闭写能力后，等待完全终止连接前延迟的时间。 */ -}}
  {{- $_terminationDelayRaw := include "base.get" (list . "terminationDelay" (dict "allowEmpty" false)) | trim }}
  {{- if $_terminationDelayRaw }}
    {{- $_terminationDelayScalar := include "base.scalar" $_terminationDelayRaw | fromYaml }}
    {{- if or (eq $_terminationDelayScalar.kind "int") (eq $_terminationDelayScalar.kind "int64") }}
      {{- include "base.field" (list "terminationDelay" (int (include "base.signedInt" $_terminationDelayScalar.value)) "base.int") }}

    {{- else if and (eq $_terminationDelayScalar.kind "float64") (mustRegexMatch $_const.TYPES.INT $_terminationDelayScalar.value) }}
      {{- include "base.field" (list "terminationDelay" (int (include "base.signedInt" $_terminationDelayScalar.value)) "base.int") }}

    {{- else if eq $_terminationDelayScalar.kind "string" }}
      {{- $terminationDelay := trim $_terminationDelayScalar.value }}
      {{- if $terminationDelay }}
        {{- if not (mustRegexMatch $_const.TRAEFIK.DURATION $terminationDelay) }}
          {{- fail (printf "[traefik.tcp.serversTransportTCPSpec] terminationDelay: must match duration pattern (%s), got '%s'" $_const.TRAEFIK.DURATION $terminationDelay) }}
        {{- end }}
        {{- if mustRegexMatch $_const.TYPES.INT $terminationDelay }}
          {{- include "base.field" (list "terminationDelay" $terminationDelay "quote") }}

        {{- else }}
          {{- include "base.field" (list "terminationDelay" $terminationDelay) }}
        {{- end }}
      {{- end }}

    {{- else }}
      {{- fail (printf "[traefik.tcp.serversTransportTCPSpec] terminationDelay: must be integer or string type, got '%s'" $_terminationDelayScalar.kind) }}
    {{- end }}
  {{- end }}

  {{- /* tls（TLS, 可选）: TLS 配置。 */ -}}
  {{- $_tlsRaw := include "base.get" (list . "tls") | trim }}
  {{- if $_tlsRaw }}
    {{- $_tlsParsed := $_tlsRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_tlsParsed) "true" }}
      {{- fail "[traefik.tcp.serversTransportTCPSpec] tls: must be object type" }}
    {{- end }}
    {{- $_tlsRendered := include "traefik.definitions.serversTransportTCPTLS" $_tlsParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_tlsRendered) "true" }}
      {{- fail "[traefik.tcp.serversTransportTCPSpec] tls: traefik.definitions.serversTransportTCPTLS returned invalid YAML" }}
    {{- end }}
    {{- if $_tlsRendered }}
      {{- include "base.field" (list "tls" $_tlsRendered "base.map") }}
    {{- end }}
  {{- end }}
{{- end }}
