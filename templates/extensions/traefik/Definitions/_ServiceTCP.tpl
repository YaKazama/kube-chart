{{- /*
  渲染 ServiceTCP 字段片段。

  行为 (按 CRD schema 字段顺序):
    - name (string, 必填): 资源名称（RFC 1123 子域名）。
    - namespace (string, 可选): 所引用 Kubernetes Service 所在命名空间。
    - nativeLB (boolean, 可选): 创建负载均衡时，NativeLB 决定 LB 后端直接使用 Pod IP，还是仅使用 Kubernetes Service 的 clusterIP；Kubernetes Service 自身负责到 Pod 的负载均衡。默认 false。
    - nodePortLB (boolean, 可选): 创建负载均衡时，当 Service 类型为 NodePort 时，NodePortLB 决定 LB 后端是否直接使用节点内网 IP 的 nodePort。适用于 Traefik 运行在集群外但与节点同网络的场景。默认 false。
    - port (integer 或 string, 必填): Kubernetes Service 的端口，可引用命名端口。
    - proxyProtocol (ProxyProtocol, 可选): PROXY protocol 配置。已弃用：未来 API 版本不再支持，请改用 serversTransport 配置 ProxyProtocol。
    - serversTransport (string, 可选): 要使用的 ServersTransportTCP 资源名称，用于配置 Traefik 与服务器之间的传输；只能用于 Kubernetes Service。
    - terminationDelay (integer, 可选): 对端关闭写能力后，代理等待关闭读能力从而完全终止连接的截止时间。单位为毫秒，默认 100；负值表示无限期（读能力永不关闭）。已弃用：未来 API 版本不再支持，请改用 ServersTransport 配置 terminationDelay。
    - tls (boolean, 可选): 拨号后端时是否使用 TLS。
    - weight (integer, 可选): 在多个 Kubernetes Service 之间负载均衡时使用的权重。

  边界:
    - 只输出 ServiceTCP 的字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.definitions.serviceTCP] 前缀；委托 base.* 时保留其自身前缀。

  入参: ServiceTCP map。

  返回值: ServiceTCP 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.definitions.serviceTCP" (dict "name" "example" "port" 8080) }}
*/ -}}
{{- define "traefik.definitions.serviceTCP" -}}
  {{- $_const := include "base.env" "" | fromYaml }}

  {{- /* name（string, 必填）: 资源名称（RFC 1123 子域名）。 */ -}}
  {{- $name := include "base.string.normalize" (include "base.get" (list . "name")) | trim }}
  {{- if not $name }}
    {{- fail "[traefik.definitions.serviceTCP] name: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "name" $name) }}

  {{- /* namespace（string, 可选）: 所引用 Kubernetes Service 所在命名空间。 */ -}}
  {{- $namespace := include "base.string.normalize" (include "base.get" (list . "namespace")) | trim }}
  {{- if $namespace }}
    {{- include "base.field" (list "namespace" $namespace) }}
  {{- end }}

  {{- /* nativeLB（boolean, 可选）: 创建负载均衡时，NativeLB 决定 LB 后端直接使用 Pod IP，还是仅使用 Kubernetes Service 的 clusterIP；Kubernetes Service 自身负责到 Pod 的负载均衡。默认 false。 */ -}}
  {{- $nativeLB := include "base.scalar.bool" (include "base.get" (list . "nativeLB") | trim) }}
  {{- if $nativeLB }}
    {{- include "base.field" (list "nativeLB" $nativeLB "base.bool") }}
  {{- end }}

  {{- /* nodePortLB（boolean, 可选）: 创建负载均衡时，当 Service 类型为 NodePort 时，NodePortLB 决定 LB 后端是否直接使用节点内网 IP 的 nodePort。适用于 Traefik 运行在集群外但与节点同网络的场景。默认 false。 */ -}}
  {{- $nodePortLB := include "base.scalar.bool" (include "base.get" (list . "nodePortLB") | trim) }}
  {{- if $nodePortLB }}
    {{- include "base.field" (list "nodePortLB" $nodePortLB "base.bool") }}
  {{- end }}

  {{- /* port（integer 或 string, 必填）: Kubernetes Service 的端口，可引用命名端口。 */ -}}
  {{- $_portRaw := include "base.get" (list . "port" (dict "allowEmpty" false)) | trim }}
  {{- if not $_portRaw }}
    {{- fail "[traefik.definitions.serviceTCP] port: required field is missing or empty" }}
  {{- end }}
  {{- $_portScalar := include "base.scalar" $_portRaw | fromYaml }}
  {{- if or (eq $_portScalar.kind "int") (eq $_portScalar.kind "int64") }}
    {{- include "base.field" (list "port" (int (include "base.signedInt" $_portScalar.value)) "base.int") }}

  {{- else if and (eq $_portScalar.kind "float64") (mustRegexMatch $_const.TYPES.INT $_portScalar.value) }}
    {{- include "base.field" (list "port" (int (include "base.signedInt" $_portScalar.value)) "base.int") }}

  {{- else if eq $_portScalar.kind "string" }}
    {{- $port := trim $_portScalar.value }}
    {{- if $port }}
      {{- if mustRegexMatch $_const.TYPES.INT $port }}
        {{- include "base.field" (list "port" $port "quote") }}

      {{- else }}
        {{- include "base.field" (list "port" $port) }}
      {{- end }}
    {{- end }}

  {{- else }}
    {{- fail (printf "[traefik.definitions.serviceTCP] port: must be integer or string type, got '%s'" $_portScalar.kind) }}
  {{- end }}

  {{- /* proxyProtocol（ProxyProtocol, 可选）: PROXY protocol 配置。已弃用：未来 API 版本不再支持，请改用 serversTransport 配置 ProxyProtocol。 */ -}}
  {{- $_proxyProtocolRaw := include "base.get" (list . "proxyProtocol") | trim }}
  {{- if $_proxyProtocolRaw }}
    {{- $_proxyProtocolParsed := $_proxyProtocolRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_proxyProtocolParsed) "true" }}
      {{- fail "[traefik.definitions.serviceTCP] proxyProtocol: must be object type" }}
    {{- end }}
    {{- $_proxyProtocolRendered := include "traefik.definitions.proxyProtocol" $_proxyProtocolParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_proxyProtocolRendered) "true" }}
      {{- fail "[traefik.definitions.serviceTCP] proxyProtocol: traefik.definitions.proxyProtocol returned invalid YAML" }}
    {{- end }}
    {{- if $_proxyProtocolRendered }}
      {{- include "base.field" (list "proxyProtocol" $_proxyProtocolRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* serversTransport（string, 可选）: 要使用的 ServersTransportTCP 资源名称，用于配置 Traefik 与服务器之间的传输；只能用于 Kubernetes Service。 */ -}}
  {{- $serversTransport := include "base.string.normalize" (include "base.get" (list . "serversTransport")) | trim }}
  {{- if $serversTransport }}
    {{- include "base.field" (list "serversTransport" $serversTransport) }}
  {{- end }}

  {{- /* terminationDelay（integer, 可选）: 对端关闭写能力后，代理等待关闭读能力从而完全终止连接的截止时间。单位为毫秒，默认 100；负值表示无限期（读能力永不关闭）。已弃用：未来 API 版本不再支持，请改用 ServersTransport 配置 terminationDelay。 */ -}}
  {{- $_terminationDelayRaw := include "base.get" (list . "terminationDelay" (dict "allowEmpty" false)) | trim }}
  {{- if $_terminationDelayRaw }}
    {{- $_terminationDelayScalar := include "base.scalar" $_terminationDelayRaw | fromYaml }}
    {{- $_terminationDelayText := $_terminationDelayRaw }}
    {{- if mustRegexMatch $_const.TYPES.INT $_terminationDelayRaw }}
      {{- $_terminationDelayText = $_terminationDelayRaw }}

    {{- else if eq $_terminationDelayScalar.kind "string" }}
      {{- $_terminationDelayText = trim $_terminationDelayScalar.value }}

    {{- else if or (eq $_terminationDelayScalar.kind "int") (eq $_terminationDelayScalar.kind "int64") (eq $_terminationDelayScalar.kind "float64") }}
      {{- $_terminationDelayText = $_terminationDelayScalar.value }}

    {{- else if ne $_terminationDelayScalar.kind "invalid" }}
      {{- fail (printf "[traefik.definitions.serviceTCP] terminationDelay: must be integer type, got '%s'" $_terminationDelayScalar.kind) }}
    {{- end }}
    {{- if not (mustRegexMatch $_const.TYPES.INT $_terminationDelayText) }}
      {{- fail (printf "[traefik.definitions.serviceTCP] terminationDelay: must be integer type, got '%s'" $_terminationDelayText) }}
    {{- end }}
    {{- $terminationDelay := int (include "base.signedInt" $_terminationDelayText) }}
    {{- include "base.field" (list "terminationDelay" $terminationDelay "base.int") }}
  {{- end }}

  {{- /* tls（boolean, 可选）: 拨号后端时是否使用 TLS。 */ -}}
  {{- $tls := include "base.scalar.bool" (include "base.get" (list . "tls") | trim) }}
  {{- if $tls }}
    {{- include "base.field" (list "tls" $tls "base.bool") }}
  {{- end }}

  {{- /* weight（integer, 可选）: 在多个 Kubernetes Service 之间负载均衡时使用的权重。 */ -}}
  {{- $_weightRaw := include "base.get" (list . "weight" (dict "allowEmpty" false)) | trim }}
  {{- if $_weightRaw }}
    {{- $_weightScalar := include "base.scalar" $_weightRaw | fromYaml }}
    {{- $_weightText := $_weightRaw }}
    {{- if mustRegexMatch $_const.TYPES.INT $_weightRaw }}
      {{- $_weightText = $_weightRaw }}

    {{- else if eq $_weightScalar.kind "string" }}
      {{- $_weightText = trim $_weightScalar.value }}

    {{- else if or (eq $_weightScalar.kind "int") (eq $_weightScalar.kind "int64") (eq $_weightScalar.kind "float64") }}
      {{- $_weightText = $_weightScalar.value }}

    {{- else if ne $_weightScalar.kind "invalid" }}
      {{- fail (printf "[traefik.definitions.serviceTCP] weight: must be integer type, got '%s'" $_weightScalar.kind) }}
    {{- end }}
    {{- if not (mustRegexMatch $_const.TYPES.INT $_weightText) }}
      {{- fail (printf "[traefik.definitions.serviceTCP] weight: must be integer type, got '%s'" $_weightText) }}
    {{- end }}
    {{- $weight := int (include "base.signedInt" $_weightText) }}
    {{- if lt $weight 0 }}
      {{- fail (printf "[traefik.definitions.serviceTCP] weight: minimum is 0, got '%d'" $weight) }}
    {{- end }}
    {{- $_ := include "base.int.range" (list $weight 0) }}
    {{- include "base.field" (list "weight" $weight "base.int") }}
  {{- end }}
{{- end }}
