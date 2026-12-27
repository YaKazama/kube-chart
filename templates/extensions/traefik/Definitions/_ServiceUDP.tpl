{{- /*
  渲染 ServiceUDP 字段片段。

  行为 (按 CRD schema 字段顺序):
    - name (string, 必填): 资源名称（RFC 1123 子域名）。
    - namespace (string, 可选): 资源所在命名空间；省略时为当前上下文命名空间。
    - nativeLB (boolean, 可选): 创建负载均衡时，NativeLB 决定 LB 后端直接使用 Pod IP，还是仅使用 Kubernetes Service 的 clusterIP；Kubernetes Service 自身负责到 Pod 的负载均衡。默认 false。
    - nodePortLB (boolean, 可选): 创建负载均衡时，当 Service 类型为 NodePort 时，NodePortLB 决定 LB 后端是否直接使用节点内网 IP 的 nodePort。适用于 Traefik 运行在集群外但与节点同网络的场景。默认 false。
    - port (integer 或 string, 必填): 健康检查端点的服务器 URL 端口。
    - weight (integer, 可选): 权重；仅当 name 引用的是 TraefikService 对象（且内嵌加权轮询）时指定。

  边界:
    - 只输出 ServiceUDP 的字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.definitions.serviceUDP] 前缀；委托 base.* 时保留其自身前缀。

  入参: ServiceUDP map。

  返回值: ServiceUDP 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.definitions.serviceUDP" (dict "name" "example" "port" 8080) }}
*/ -}}
{{- define "traefik.definitions.serviceUDP" -}}
  {{- $_const := include "base.env" "" | fromYaml }}

  {{- /* name（string, 必填）: 资源名称（RFC 1123 子域名）。 */ -}}
  {{- $name := include "base.string.normalize" (include "base.get" (list . "name")) | trim }}
  {{- if not $name }}
    {{- fail "[traefik.definitions.serviceUDP] name: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "name" $name) }}

  {{- /* namespace（string, 可选）: 资源所在命名空间；省略时为当前上下文命名空间。 */ -}}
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

  {{- /* port（integer 或 string, 必填）: 健康检查端点的服务器 URL 端口。 */ -}}
  {{- $_portRaw := include "base.get" (list . "port" (dict "allowEmpty" false)) | trim }}
  {{- if not $_portRaw }}
    {{- fail "[traefik.definitions.serviceUDP] port: required field is missing or empty" }}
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
    {{- fail (printf "[traefik.definitions.serviceUDP] port: must be integer or string type, got '%s'" $_portScalar.kind) }}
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
      {{- fail (printf "[traefik.definitions.serviceUDP] weight: must be integer type, got '%s'" $_weightScalar.kind) }}
    {{- end }}
    {{- if not (mustRegexMatch $_const.TYPES.INT $_weightText) }}
      {{- fail (printf "[traefik.definitions.serviceUDP] weight: must be integer type, got '%s'" $_weightText) }}
    {{- end }}
    {{- $weight := int (include "base.signedInt" $_weightText) }}
    {{- if lt $weight 0 }}
      {{- fail (printf "[traefik.definitions.serviceUDP] weight: minimum is 0, got '%d'" $weight) }}
    {{- end }}
    {{- $_ := include "base.int.range" (list $weight 0) }}
    {{- include "base.field" (list "weight" $weight "base.int") }}
  {{- end }}
{{- end }}
