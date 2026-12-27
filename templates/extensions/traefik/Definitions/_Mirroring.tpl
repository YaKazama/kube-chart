{{- /*
  渲染 Mirroring 字段片段。

  行为 (按 CRD schema 字段顺序):
    - healthCheck (Healthcheck, 可选): ExternalName 服务的健康检查配置。
    - kind (string, 可选): 所引用 Service 的类型（Service 或 TraefikService）。
    - maxBodySize (integer, 可选): 请求体允许的最大字节数；超过则不镜像该请求。默认 -1 表示不限制。
    - middlewares (MiddlewareRef array, 可选): 应用到该服务的 Middleware 资源引用列表。
    - mirrorBody (boolean, 可选): 是否镜像请求体，默认 true。
    - mirrors (MirrorService array, 可选): Traefik 复制流量的镜像列表。
    - name (string, 必填): 所引用的 Kubernetes Service 或 TraefikService 名称；具体类型由 kind 字段区分。
    - namespace (string, 可选): 所引用的 Kubernetes Service 或 TraefikService 所在命名空间。
    - nativeLB (boolean, 可选): 创建负载均衡时，NativeLB 决定 LB 后端直接使用 Pod IP，还是仅使用 Kubernetes Service 的 clusterIP；Kubernetes Service 自身负责到 Pod 的负载均衡。默认 false。
    - nodePortLB (boolean, 可选): 创建负载均衡时，当 Service 类型为 NodePort 时，NodePortLB 决定 LB 后端是否直接使用节点内网 IP 的 nodePort。适用于 Traefik 运行在集群外但与节点同网络的场景。默认 false。
    - passHostHeader (boolean, 可选): 是否把客户端 Host 头转发给上游 Kubernetes Service。默认 true。
    - passiveHealthCheck (PassiveHealthCheck, 可选): ExternalName 服务的被动健康检查配置。
    - port (integer 或 string, 可选): Kubernetes Service 的端口，可引用命名端口。
    - responseForwarding (ResponseForwarding, 可选): Traefik 如何把上游 Kubernetes Service 的响应转发给客户端。
    - scheme (string, 可选): 向上游 Kubernetes Service 发起请求使用的协议；Service 端口为 443 时默认 https，否则 http。
    - serversTransport (string, 可选): 要使用的 ServersTransport 资源名称，用于配置 Traefik 与服务器之间的传输；只能用于 Kubernetes Service。
    - sticky (Sticky, 可选): 粘性会话配置。
    - strategy (string, 可选): 服务器间的负载均衡策略。支持值： wrr（加权轮询）、p2c（二选一随机）、hrw（最高随机权重）、leasttime（最短响应时间）；RoundRobin 已弃用， 仅为向后兼容保留。
    - streamBody (boolean, 可选): 请求体是否在主服务读取时同时流式发送给镜像，而非先缓冲在内存再发往主服务。读取过慢的镜像会被中止，避免拖 慢主请求。mirrorBody 为 false 时无效，且不能与 maxBodySize 同时使用。默认 false。
    - weight (integer, 可选): 权重；仅当 name 引用的是 TraefikService 对象（且内嵌加权轮询）时指定。

  边界:
    - 只输出 Mirroring 的字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.definitions.mirroring] 前缀；委托 base.* 时保留其自身前缀。

  入参: Mirroring map。

  返回值: Mirroring 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.definitions.mirroring" (dict "name" "example") }}
*/ -}}
{{- define "traefik.definitions.mirroring" -}}
  {{- $_const := include "base.env" "" | fromYaml }}

  {{- /* healthCheck（Healthcheck, 可选）: ExternalName 服务的健康检查配置。 */ -}}
  {{- $_healthCheckRaw := include "base.get" (list . "healthCheck") | trim }}
  {{- if $_healthCheckRaw }}
    {{- $_healthCheckParsed := $_healthCheckRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_healthCheckParsed) "true" }}
      {{- fail "[traefik.definitions.mirroring] healthCheck: must be object type" }}
    {{- end }}
    {{- $_healthCheckRendered := include "traefik.definitions.healthCheck" $_healthCheckParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_healthCheckRendered) "true" }}
      {{- fail "[traefik.definitions.mirroring] healthCheck: traefik.definitions.healthCheck returned invalid YAML" }}
    {{- end }}
    {{- if $_healthCheckRendered }}
      {{- include "base.field" (list "healthCheck" $_healthCheckRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* kind（string, 可选）: 所引用 Service 的类型（Service 或 TraefikService）。 */ -}}
  {{- $kindAllows := list "Service" "TraefikService" }}
  {{- $kind := include "base.string.normalize" (include "base.get" (list . "kind")) | trim }}
  {{- if $kind }}
    {{- $kind = include "base.string.enum" (list $kind $kindAllows) }}
    {{- include "base.field" (list "kind" $kind "" $kindAllows) }}
  {{- end }}

  {{- /* maxBodySize（integer, 可选）: 请求体允许的最大字节数；超过则不镜像该请求。默认 -1 表示不限制。 */ -}}
  {{- $_maxBodySizeRaw := include "base.get" (list . "maxBodySize" (dict "allowEmpty" false)) | trim }}
  {{- if $_maxBodySizeRaw }}
    {{- $_maxBodySizeScalar := include "base.scalar" $_maxBodySizeRaw | fromYaml }}
    {{- $_maxBodySizeText := $_maxBodySizeRaw }}
    {{- if mustRegexMatch $_const.TYPES.INT $_maxBodySizeRaw }}
      {{- $_maxBodySizeText = $_maxBodySizeRaw }}

    {{- else if eq $_maxBodySizeScalar.kind "string" }}
      {{- $_maxBodySizeText = trim $_maxBodySizeScalar.value }}

    {{- else if or (eq $_maxBodySizeScalar.kind "int") (eq $_maxBodySizeScalar.kind "int64") (eq $_maxBodySizeScalar.kind "float64") }}
      {{- $_maxBodySizeText = $_maxBodySizeScalar.value }}

    {{- else if ne $_maxBodySizeScalar.kind "invalid" }}
      {{- fail (printf "[traefik.definitions.mirroring] maxBodySize: must be integer type, got '%s'" $_maxBodySizeScalar.kind) }}
    {{- end }}
    {{- if not (mustRegexMatch $_const.TYPES.INT $_maxBodySizeText) }}
      {{- fail (printf "[traefik.definitions.mirroring] maxBodySize: must be integer type, got '%s'" $_maxBodySizeText) }}
    {{- end }}
    {{- $maxBodySize := int (include "base.signedInt" $_maxBodySizeText) }}
    {{- include "base.field" (list "maxBodySize" $maxBodySize "base.int") }}
  {{- end }}

  {{- /* middlewares（MiddlewareRef array, 可选）: 应用到该服务的 Middleware 资源引用列表。 */ -}}
  {{- $_middlewaresParsed := include "base.get" (list . "middlewares") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_middlewaresParsed) "true" }}
    {{- fail "[traefik.definitions.mirroring] middlewares: must be array type" }}
  {{- end }}
  {{- $middlewares := list }}
  {{- range $index, $_item := $_middlewaresParsed }}
    {{- if kindIs "map" $_item }}
      {{- $_rendered := include "traefik.definitions.middlewareRef" $_item | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
        {{- fail (printf "[traefik.definitions.mirroring] middlewares[%d]: traefik.definitions.middlewareRef returned invalid YAML" $index) }}
      {{- end }}
      {{- if $_rendered }}
        {{- $middlewares = mustAppend $middlewares $_rendered }}
      {{- end }}

    {{- else if not (kindIs "invalid" $_item) }}
      {{- fail (printf "[traefik.definitions.mirroring] middlewares[%d]: must be object type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
  {{- end }}
  {{- if $middlewares }}
    {{- include "base.field" (list "middlewares" $middlewares "base.slice") }}
  {{- end }}

  {{- /* mirrorBody（boolean, 可选）: 是否镜像请求体，默认 true。 */ -}}
  {{- $mirrorBody := include "base.scalar.bool" (include "base.get" (list . "mirrorBody") | trim) }}
  {{- if $mirrorBody }}
    {{- include "base.field" (list "mirrorBody" $mirrorBody "base.bool") }}
  {{- end }}

  {{- /* mirrors（MirrorService array, 可选）: Traefik 复制流量的镜像列表。 */ -}}
  {{- $_mirrorsParsed := include "base.get" (list . "mirrors") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_mirrorsParsed) "true" }}
    {{- fail "[traefik.definitions.mirroring] mirrors: must be array type" }}
  {{- end }}
  {{- $mirrors := list }}
  {{- range $index, $_item := $_mirrorsParsed }}
    {{- if kindIs "map" $_item }}
      {{- $_rendered := include "traefik.definitions.mirrorService" $_item | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
        {{- fail (printf "[traefik.definitions.mirroring] mirrors[%d]: traefik.definitions.mirrorService returned invalid YAML" $index) }}
      {{- end }}
      {{- if $_rendered }}
        {{- $mirrors = mustAppend $mirrors $_rendered }}
      {{- end }}

    {{- else if not (kindIs "invalid" $_item) }}
      {{- fail (printf "[traefik.definitions.mirroring] mirrors[%d]: must be object type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
  {{- end }}
  {{- if $mirrors }}
    {{- include "base.field" (list "mirrors" $mirrors "base.slice") }}
  {{- end }}

  {{- /* name（string, 必填）: 所引用的 Kubernetes Service 或 TraefikService 名称；具体类型由 kind 字段区分。 */ -}}
  {{- $name := include "base.string.normalize" (include "base.get" (list . "name")) | trim }}
  {{- if not $name }}
    {{- fail "[traefik.definitions.mirroring] name: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "name" $name) }}

  {{- /* namespace（string, 可选）: 所引用的 Kubernetes Service 或 TraefikService 所在命名空间。 */ -}}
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

  {{- /* passHostHeader（boolean, 可选）: 是否把客户端 Host 头转发给上游 Kubernetes Service。默认 true。 */ -}}
  {{- $passHostHeader := include "base.scalar.bool" (include "base.get" (list . "passHostHeader") | trim) }}
  {{- if $passHostHeader }}
    {{- include "base.field" (list "passHostHeader" $passHostHeader "base.bool") }}
  {{- end }}

  {{- /* passiveHealthCheck（PassiveHealthCheck, 可选）: ExternalName 服务的被动健康检查配置。 */ -}}
  {{- $_passiveHealthCheckRaw := include "base.get" (list . "passiveHealthCheck") | trim }}
  {{- if $_passiveHealthCheckRaw }}
    {{- $_passiveHealthCheckParsed := $_passiveHealthCheckRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_passiveHealthCheckParsed) "true" }}
      {{- fail "[traefik.definitions.mirroring] passiveHealthCheck: must be object type" }}
    {{- end }}
    {{- $_passiveHealthCheckRendered := include "traefik.definitions.passiveHealthCheck" $_passiveHealthCheckParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_passiveHealthCheckRendered) "true" }}
      {{- fail "[traefik.definitions.mirroring] passiveHealthCheck: traefik.definitions.passiveHealthCheck returned invalid YAML" }}
    {{- end }}
    {{- if $_passiveHealthCheckRendered }}
      {{- include "base.field" (list "passiveHealthCheck" $_passiveHealthCheckRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* port（integer 或 string, 可选）: Kubernetes Service 的端口，可引用命名端口。 */ -}}
  {{- $_portRaw := include "base.get" (list . "port" (dict "allowEmpty" false)) | trim }}
  {{- if $_portRaw }}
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
      {{- fail (printf "[traefik.definitions.mirroring] port: must be integer or string type, got '%s'" $_portScalar.kind) }}
    {{- end }}
  {{- end }}

  {{- /* responseForwarding（ResponseForwarding, 可选）: Traefik 如何把上游 Kubernetes Service 的响应转发给客户端。 */ -}}
  {{- $_responseForwardingRaw := include "base.get" (list . "responseForwarding") | trim }}
  {{- if $_responseForwardingRaw }}
    {{- $_responseForwardingParsed := $_responseForwardingRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_responseForwardingParsed) "true" }}
      {{- fail "[traefik.definitions.mirroring] responseForwarding: must be object type" }}
    {{- end }}
    {{- $_responseForwardingRendered := include "traefik.definitions.responseForwarding" $_responseForwardingParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_responseForwardingRendered) "true" }}
      {{- fail "[traefik.definitions.mirroring] responseForwarding: traefik.definitions.responseForwarding returned invalid YAML" }}
    {{- end }}
    {{- if $_responseForwardingRendered }}
      {{- include "base.field" (list "responseForwarding" $_responseForwardingRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* scheme（string, 可选）: 向上游 Kubernetes Service 发起请求使用的协议；Service 端口为 443 时默认 https，否则 http。 */ -}}
  {{- $scheme := include "base.string.normalize" (include "base.get" (list . "scheme")) | trim }}
  {{- if $scheme }}
    {{- include "base.field" (list "scheme" $scheme) }}
  {{- end }}

  {{- /* serversTransport（string, 可选）: 要使用的 ServersTransport 资源名称，用于配置 Traefik 与服务器之间的传输；只能用于 Kubernetes Service。 */ -}}
  {{- $serversTransport := include "base.string.normalize" (include "base.get" (list . "serversTransport")) | trim }}
  {{- if $serversTransport }}
    {{- include "base.field" (list "serversTransport" $serversTransport) }}
  {{- end }}

  {{- /* sticky（Sticky, 可选）: 粘性会话配置。 */ -}}
  {{- $_stickyRaw := include "base.get" (list . "sticky") | trim }}
  {{- if $_stickyRaw }}
    {{- $_stickyParsed := $_stickyRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_stickyParsed) "true" }}
      {{- fail "[traefik.definitions.mirroring] sticky: must be object type" }}
    {{- end }}
    {{- $_stickyRendered := include "traefik.definitions.sticky" $_stickyParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_stickyRendered) "true" }}
      {{- fail "[traefik.definitions.mirroring] sticky: traefik.definitions.sticky returned invalid YAML" }}
    {{- end }}
    {{- if $_stickyRendered }}
      {{- include "base.field" (list "sticky" $_stickyRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* strategy（string, 可选）: 服务器间的负载均衡策略。支持值： wrr（加权轮询）、p2c（二选一随机）、hrw（最高随机权重）、leasttime（最短响应时间）；RoundRobin 已弃用， 仅为向后兼容保留。 */ -}}
  {{- $strategyAllows := list "wrr" "p2c" "hrw" "leasttime" "RoundRobin" }}
  {{- $strategy := include "base.string.normalize" (include "base.get" (list . "strategy")) | trim }}
  {{- if $strategy }}
    {{- $strategy = include "base.string.enum" (list $strategy $strategyAllows) }}
    {{- include "base.field" (list "strategy" $strategy "" $strategyAllows) }}
  {{- end }}

  {{- /* streamBody（boolean, 可选）: 请求体是否在主服务读取时同时流式发送给镜像，而非先缓冲在内存再发往主服务。读取过慢的镜像会被中止，避免拖 慢主请求。mirrorBody 为 false 时无效，且不能与 maxBodySize 同时使用。默认 false。 */ -}}
  {{- $streamBody := include "base.scalar.bool" (include "base.get" (list . "streamBody") | trim) }}
  {{- if $streamBody }}
    {{- include "base.field" (list "streamBody" $streamBody "base.bool") }}
  {{- end }}

  {{- /* weight（integer, 可选）: 权重；仅当 name 引用的是 TraefikService 对象（且内嵌加权轮询）时指定。 */ -}}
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
      {{- fail (printf "[traefik.definitions.mirroring] weight: must be integer type, got '%s'" $_weightScalar.kind) }}
    {{- end }}
    {{- if not (mustRegexMatch $_const.TYPES.INT $_weightText) }}
      {{- fail (printf "[traefik.definitions.mirroring] weight: must be integer type, got '%s'" $_weightText) }}
    {{- end }}
    {{- $weight := int (include "base.signedInt" $_weightText) }}
    {{- if lt $weight 0 }}
      {{- fail (printf "[traefik.definitions.mirroring] weight: minimum is 0, got '%d'" $weight) }}
    {{- end }}
    {{- $_ := include "base.int.range" (list $weight 0) }}
    {{- include "base.field" (list "weight" $weight "base.int") }}
  {{- end }}
{{- end }}
