{{- /*
  渲染 ServersTransportSpec 字段片段。

  行为 (按 CRD schema 字段顺序):
    - certificatesSecrets (string array, 可选): 用于 mTLS 的客户端证书 Secret 列表。
    - cipherSuites (string array, 可选): 与后端服务器通信时使用的加密套件列表。
    - curvePreferences (string array, 可选): 与后端服务器通信时提供的密钥交换（椭圆曲线）列表。
    - disableHTTP2 (boolean, 可选): 是否为与后端服务器的连接禁用 HTTP/2。
    - forwardingTimeouts (ForwardingTimeouts, 可选): 转发到后端服务器的请求超时配置。
    - insecureSkipVerify (boolean, 可选): 是否跳过服务端证书校验。
    - maxIdleConnsPerHost (integer, 可选): 每个主机保留的最大空闲（keep-alive）连接数。
    - maxVersion (string, 可选): 与后端服务器通信时使用的最高 TLS 版本。
    - minVersion (string, 可选): 与后端服务器通信时使用的最低 TLS 版本。
    - peerCertSANs (SAN array, 可选): 在对端证书校验时用于匹配 SAN 的对端证书主体备用名称列表。
    - peerCertURI (string, 可选): 对端证书校验时用于匹配 SAN URI 的对端证书 URI。已弃用：请改用 peerCertSANs。
    - rootCAs (RootCA array, 可选): 用于校验服务端证书的 CA 证书 Secret 或 ConfigMap 列表。
    - rootCAsSecrets (string array, 可选): 用于校验自签名证书的 CA Secret 列表。已弃用：请改用 rootCAs。
    - serverName (string, 可选): 联系服务器时使用的服务器名称（SNI）。
    - spiffe (Spiffe, 可选): SPIFFE 配置。

  边界:
    - 只输出 ServersTransport 的 Spec 字段片段，不输出 apiVersion、kind、metadata 与 status；未知字段忽略。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.http.serversTransportSpec] 前缀；委托 base.* 或 traefik.definitions.* 时保留其自身前缀。

  入参: ServersTransportSpec 的字段上下文 map（不包含 spec 外层键）。

  返回值: ServersTransportSpec 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.http.serversTransportSpec" (dict "certificatesSecrets" (list "example")) }}
*/ -}}
{{- define "traefik.http.serversTransportSpec" -}}
  {{- $_const := include "base.env" "" | fromYaml }}

  {{- /* certificatesSecrets（string array, 可选）: 用于 mTLS 的客户端证书 Secret 列表。 */ -}}
  {{- $_certificatesSecretsParsed := include "base.get" (list . "certificatesSecrets") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_certificatesSecretsParsed) "true" }}
    {{- fail "[traefik.http.serversTransportSpec] certificatesSecrets: must be array type" }}
  {{- end }}
  {{- $certificatesSecrets := list }}
  {{- range $index, $_item := $_certificatesSecretsParsed }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail (printf "[traefik.http.serversTransportSpec] certificatesSecrets[%d]: must be string type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
    {{- $certificatesSecrets = mustAppend $certificatesSecrets (trim $_item) }}
  {{- end }}
  {{- if $certificatesSecrets }}
    {{- include "base.field" (list "certificatesSecrets" $certificatesSecrets "base.slice") }}
  {{- end }}

  {{- /* cipherSuites（string array, 可选）: 与后端服务器通信时使用的加密套件列表。 */ -}}
  {{- $_cipherSuitesParsed := include "base.get" (list . "cipherSuites") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_cipherSuitesParsed) "true" }}
    {{- fail "[traefik.http.serversTransportSpec] cipherSuites: must be array type" }}
  {{- end }}
  {{- $cipherSuites := list }}
  {{- range $index, $_item := $_cipherSuitesParsed }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail (printf "[traefik.http.serversTransportSpec] cipherSuites[%d]: must be string type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
    {{- $cipherSuites = mustAppend $cipherSuites (trim $_item) }}
  {{- end }}
  {{- if $cipherSuites }}
    {{- include "base.field" (list "cipherSuites" $cipherSuites "base.slice") }}
  {{- end }}

  {{- /* curvePreferences（string array, 可选）: 与后端服务器通信时提供的密钥交换（椭圆曲线）列表。 */ -}}
  {{- $_curvePreferencesParsed := include "base.get" (list . "curvePreferences") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_curvePreferencesParsed) "true" }}
    {{- fail "[traefik.http.serversTransportSpec] curvePreferences: must be array type" }}
  {{- end }}
  {{- $curvePreferences := list }}
  {{- range $index, $_item := $_curvePreferencesParsed }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail (printf "[traefik.http.serversTransportSpec] curvePreferences[%d]: must be string type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
    {{- $curvePreferences = mustAppend $curvePreferences (trim $_item) }}
  {{- end }}
  {{- if $curvePreferences }}
    {{- include "base.field" (list "curvePreferences" $curvePreferences "base.slice") }}
  {{- end }}

  {{- /* disableHTTP2（boolean, 可选）: 是否为与后端服务器的连接禁用 HTTP/2。 */ -}}
  {{- $disableHTTP2 := include "base.scalar.bool" (include "base.get" (list . "disableHTTP2") | trim) }}
  {{- if $disableHTTP2 }}
    {{- include "base.field" (list "disableHTTP2" $disableHTTP2 "base.bool") }}
  {{- end }}

  {{- /* forwardingTimeouts（ForwardingTimeouts, 可选）: 转发到后端服务器的请求超时配置。 */ -}}
  {{- $_forwardingTimeoutsRaw := include "base.get" (list . "forwardingTimeouts") | trim }}
  {{- if $_forwardingTimeoutsRaw }}
    {{- $_forwardingTimeoutsParsed := $_forwardingTimeoutsRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_forwardingTimeoutsParsed) "true" }}
      {{- fail "[traefik.http.serversTransportSpec] forwardingTimeouts: must be object type" }}
    {{- end }}
    {{- $_forwardingTimeoutsRendered := include "traefik.definitions.forwardingTimeouts" $_forwardingTimeoutsParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_forwardingTimeoutsRendered) "true" }}
      {{- fail "[traefik.http.serversTransportSpec] forwardingTimeouts: traefik.definitions.forwardingTimeouts returned invalid YAML" }}
    {{- end }}
    {{- if $_forwardingTimeoutsRendered }}
      {{- include "base.field" (list "forwardingTimeouts" $_forwardingTimeoutsRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* insecureSkipVerify（boolean, 可选）: 禁用 SSL 证书校验。 */ -}}
  {{- $insecureSkipVerify := include "base.scalar.bool" (include "base.get" (list . "insecureSkipVerify") | trim) }}
  {{- if $insecureSkipVerify }}
    {{- include "base.field" (list "insecureSkipVerify" $insecureSkipVerify "base.bool") }}
  {{- end }}

  {{- /* maxIdleConnsPerHost（integer, 可选）: 每个主机保留的最大空闲（keep-alive）连接数。 */ -}}
  {{- $_maxIdleConnsPerHostRaw := include "base.get" (list . "maxIdleConnsPerHost" (dict "allowEmpty" false)) | trim }}
  {{- if $_maxIdleConnsPerHostRaw }}
    {{- $_maxIdleConnsPerHostScalar := include "base.scalar" $_maxIdleConnsPerHostRaw | fromYaml }}
    {{- $_maxIdleConnsPerHostText := $_maxIdleConnsPerHostRaw }}
    {{- if mustRegexMatch $_const.TYPES.INT $_maxIdleConnsPerHostRaw }}
      {{- $_maxIdleConnsPerHostText = $_maxIdleConnsPerHostRaw }}

    {{- else if eq $_maxIdleConnsPerHostScalar.kind "string" }}
      {{- $_maxIdleConnsPerHostText = trim $_maxIdleConnsPerHostScalar.value }}

    {{- else if or (eq $_maxIdleConnsPerHostScalar.kind "int") (eq $_maxIdleConnsPerHostScalar.kind "int64") (eq $_maxIdleConnsPerHostScalar.kind "float64") }}
      {{- $_maxIdleConnsPerHostText = $_maxIdleConnsPerHostScalar.value }}

    {{- else if ne $_maxIdleConnsPerHostScalar.kind "invalid" }}
      {{- fail (printf "[traefik.http.serversTransportSpec] maxIdleConnsPerHost: must be integer type, got '%s'" $_maxIdleConnsPerHostScalar.kind) }}
    {{- end }}
    {{- if not (mustRegexMatch $_const.TYPES.INT $_maxIdleConnsPerHostText) }}
      {{- fail (printf "[traefik.http.serversTransportSpec] maxIdleConnsPerHost: must be integer type, got '%s'" $_maxIdleConnsPerHostText) }}
    {{- end }}
    {{- $maxIdleConnsPerHost := int (include "base.signedInt" $_maxIdleConnsPerHostText) }}
    {{- if lt $maxIdleConnsPerHost -1 }}
      {{- fail (printf "[traefik.http.serversTransportSpec] maxIdleConnsPerHost: minimum is -1, got '%d'" $maxIdleConnsPerHost) }}
    {{- end }}
    {{- $_ := include "base.int.range" (list $maxIdleConnsPerHost -1) }}
    {{- include "base.field" (list "maxIdleConnsPerHost" $maxIdleConnsPerHost "base.int") }}
  {{- end }}

  {{- /* maxVersion（string, 可选）: 与后端服务器通信时使用的最高 TLS 版本。 */ -}}
  {{- $maxVersion := include "base.string.normalize" (include "base.get" (list . "maxVersion")) | trim }}
  {{- if $maxVersion }}
    {{- include "base.field" (list "maxVersion" $maxVersion) }}
  {{- end }}

  {{- /* minVersion（string, 可选）: 与后端服务器通信时使用的最低 TLS 版本。 */ -}}
  {{- $minVersion := include "base.string.normalize" (include "base.get" (list . "minVersion")) | trim }}
  {{- if $minVersion }}
    {{- include "base.field" (list "minVersion" $minVersion) }}
  {{- end }}

  {{- /* peerCertSANs（SAN array, 可选）: 在对端证书校验时用于匹配 SAN 的对端证书主体备用名称列表。 */ -}}
  {{- $_peerCertSANsParsed := include "base.get" (list . "peerCertSANs") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_peerCertSANsParsed) "true" }}
    {{- fail "[traefik.http.serversTransportSpec] peerCertSANs: must be array type" }}
  {{- end }}
  {{- $peerCertSANs := list }}
  {{- range $index, $_item := $_peerCertSANsParsed }}
    {{- if kindIs "map" $_item }}
      {{- $_rendered := include "traefik.definitions.san" $_item | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
        {{- fail (printf "[traefik.http.serversTransportSpec] peerCertSANs[%d]: traefik.definitions.san returned invalid YAML" $index) }}
      {{- end }}
      {{- if $_rendered }}
        {{- $peerCertSANs = mustAppend $peerCertSANs $_rendered }}
      {{- end }}

    {{- else if not (kindIs "invalid" $_item) }}
      {{- fail (printf "[traefik.http.serversTransportSpec] peerCertSANs[%d]: must be object type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
  {{- end }}
  {{- if $peerCertSANs }}
    {{- include "base.field" (list "peerCertSANs" $peerCertSANs "base.slice") }}
  {{- end }}

  {{- /* peerCertURI（string, 可选）: 对端证书校验时用于匹配 SAN URI 的对端证书 URI。已弃用：请改用 peerCertSANs。 */ -}}
  {{- $peerCertURI := include "base.string.normalize" (include "base.get" (list . "peerCertURI")) | trim }}
  {{- if $peerCertURI }}
    {{- include "base.field" (list "peerCertURI" $peerCertURI) }}
  {{- end }}

  {{- /* rootCAs（RootCA array, 可选）: 用于校验服务端证书的 CA 证书 Secret 或 ConfigMap 列表。 */ -}}
  {{- $_rootCAsParsed := include "base.get" (list . "rootCAs") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_rootCAsParsed) "true" }}
    {{- fail "[traefik.http.serversTransportSpec] rootCAs: must be array type" }}
  {{- end }}
  {{- $rootCAs := list }}
  {{- range $index, $_item := $_rootCAsParsed }}
    {{- if kindIs "map" $_item }}
      {{- $_rendered := include "traefik.definitions.rootCA" $_item | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
        {{- fail (printf "[traefik.http.serversTransportSpec] rootCAs[%d]: traefik.definitions.rootCA returned invalid YAML" $index) }}
      {{- end }}
      {{- if $_rendered }}
        {{- $rootCAs = mustAppend $rootCAs $_rendered }}
      {{- end }}

    {{- else if not (kindIs "invalid" $_item) }}
      {{- fail (printf "[traefik.http.serversTransportSpec] rootCAs[%d]: must be object type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
  {{- end }}
  {{- if $rootCAs }}
    {{- include "base.field" (list "rootCAs" $rootCAs "base.slice") }}
  {{- end }}

  {{- /* rootCAsSecrets（string array, 可选）: 用于校验自签名证书的 CA Secret 列表。已弃用：请改用 rootCAs。 */ -}}
  {{- $_rootCAsSecretsParsed := include "base.get" (list . "rootCAsSecrets") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_rootCAsSecretsParsed) "true" }}
    {{- fail "[traefik.http.serversTransportSpec] rootCAsSecrets: must be array type" }}
  {{- end }}
  {{- $rootCAsSecrets := list }}
  {{- range $index, $_item := $_rootCAsSecretsParsed }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail (printf "[traefik.http.serversTransportSpec] rootCAsSecrets[%d]: must be string type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
    {{- $rootCAsSecrets = mustAppend $rootCAsSecrets (trim $_item) }}
  {{- end }}
  {{- if $rootCAsSecrets }}
    {{- include "base.field" (list "rootCAsSecrets" $rootCAsSecrets "base.slice") }}
  {{- end }}

  {{- /* serverName（string, 可选）: 联系服务器时使用的服务器名称（SNI）。 */ -}}
  {{- $serverName := include "base.string.normalize" (include "base.get" (list . "serverName")) | trim }}
  {{- if $serverName }}
    {{- include "base.field" (list "serverName" $serverName) }}
  {{- end }}

  {{- /* spiffe（Spiffe, 可选）: SPIFFE 配置。 */ -}}
  {{- $_spiffeRaw := include "base.get" (list . "spiffe") | trim }}
  {{- if $_spiffeRaw }}
    {{- $_spiffeParsed := $_spiffeRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_spiffeParsed) "true" }}
      {{- fail "[traefik.http.serversTransportSpec] spiffe: must be object type" }}
    {{- end }}
    {{- $_spiffeRendered := include "traefik.definitions.spiffe" $_spiffeParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_spiffeRendered) "true" }}
      {{- fail "[traefik.http.serversTransportSpec] spiffe: traefik.definitions.spiffe returned invalid YAML" }}
    {{- end }}
    {{- if $_spiffeRendered }}
      {{- include "base.field" (list "spiffe" $_spiffeRendered "base.map") }}
    {{- end }}
  {{- end }}
{{- end }}
