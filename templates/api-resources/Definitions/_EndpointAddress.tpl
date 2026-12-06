{{- /*
  渲染 Kubernetes EndpointAddress 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - hostname (string, 可选): 非空时按 YAML 标量语义解码并以带引号标量输出。
    - ip (string, 必填): 按 YAML 标量语义解码并 trim；必须是 IPv4/IPv6，且不得为 loopback、link-local 或 link-local multicast；以带引号标量输出。
    - nodeName (string, 可选): 非空时按 YAML 标量语义解码并以带引号标量输出。
    - targetRef (ObjectReference, 可选): 委托 definitions.objectReference 渲染。

  边界:
    - 只输出 hostname、ip、nodeName、targetRef，不包含父级键。
    - ip 缺失、空白、非法或命中 K8s API 禁止范围时中断。
    - hostname、nodeName 只做 string 类型归一化，不校验格式。
    - targetRef 不是对象或 definitions.objectReference 输出非法 YAML 时中断。
    - 除上述字段及其同级别名以外的入参字段静默忽略。

  入参: 上下文 map，可包含以下字段:
    - hostname  (string, 可选)         Endpoint 主机名
    - ip        (string, 必填)         Endpoint IP 地址
    - nodeName  (string, 可选)         Endpoint 所在节点名称
    - targetRef (ObjectReference, 可选) 提供该 Endpoint 的对象引用

  返回值: 可嵌入 addresses 或 notReadyAddresses 元素的 EndpointAddress YAML 字段片段。

  示例:
    {{- include "definitions.endpointAddress" (dict "ip" "10.0.0.1" "hostname" "node.example") }}
    {{- include "definitions.endpointAddress" (dict "ip" "10.0.0.1" "targetRef" (dict "kind" "Pod" "name" "web")) }}
*/ -}}
{{- define "definitions.endpointAddress" -}}
  {{- /* hostname（string, 可选）: 取值、trim，非空时以带引号标量渲染。 */ -}}
  {{- $hostname := include "base.string.normalize" (include "base.get" (list . "hostname")) | trim }}
  {{- if $hostname }}
    {{- include "base.field" (list "hostname" $hostname "quote") }}
  {{- end }}

  {{- /* ip（string, 必填）: 取值、trim，按 IPv4/IPv6 与 K8s API 禁止范围校验后渲染。 */ -}}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $ip := include "base.string.normalize" (include "base.get" (list . "ip" (dict "required" true))) | trim }}
  {{- if not $ip }}
    {{- fail "[definitions.endpointAddress] ip: required field is missing or empty" }}
  {{- end }}
  {{- if mustRegexMatch $const.NET.IPV4 $ip }}
    {{- if mustRegexMatch $const.NET.IPV4_LOOPBACK $ip }}
      {{- fail (printf "[definitions.endpointAddress] ip: '%s' is a loopback address" $ip) }}
    {{- else if mustRegexMatch $const.NET.IPV4_LINK_LOCAL $ip }}
      {{- fail (printf "[definitions.endpointAddress] ip: '%s' is a link-local address" $ip) }}
    {{- else if mustRegexMatch $const.NET.IPV4_LINK_LOCAL_MULTICAST $ip }}
      {{- fail (printf "[definitions.endpointAddress] ip: '%s' is a link-local multicast address" $ip) }}
    {{- end }}
  {{- else if mustRegexMatch $const.NET.IPV6 $ip }}
    {{- if mustRegexMatch $const.NET.IPV6_LOOPBACK $ip }}
      {{- fail (printf "[definitions.endpointAddress] ip: '%s' is a loopback address" $ip) }}
    {{- else if mustRegexMatch $const.NET.IPV6_LINK_LOCAL $ip }}
      {{- fail (printf "[definitions.endpointAddress] ip: '%s' is a link-local address" $ip) }}
    {{- else if mustRegexMatch $const.NET.IPV6_LINK_LOCAL_MULTICAST $ip }}
      {{- fail (printf "[definitions.endpointAddress] ip: '%s' is a link-local multicast address" $ip) }}
    {{- end }}
  {{- else }}
    {{- fail (printf "[definitions.endpointAddress] ip: '%s' is not a valid IPv4 or IPv6 address" $ip) }}
  {{- end }}
  {{- include "base.field" (list "ip" $ip "quote") }}

  {{- /* nodeName（string, 可选）: 取值、trim，非空时以带引号标量渲染。 */ -}}
  {{- $nodeName := include "base.string.normalize" (include "base.get" (list . "nodeName")) | trim }}
  {{- if $nodeName }}
    {{- include "base.field" (list "nodeName" $nodeName "quote") }}
  {{- end }}

  {{- /* targetRef（ObjectReference, 可选）: 取值、空 map 跳过，非空时委托 definitions.objectReference 渲染。 */ -}}
  {{- $targetRefRaw := include "base.structField" (dict "owner" "definitions.endpointAddress" "key" "targetRef" "define" "definitions.objectReference" "raw" (include "base.get" (list . "targetRef")) "typeError" "must be object type") }}
  {{- $targetRef := $targetRefRaw | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $targetRef) "true" }}
    {{- fail "[definitions.endpointAddress] targetRef: invalid YAML output from base.structField" }}
  {{- end }}
  {{- if $targetRef }}
    {{- include "base.field" (list "targetRef" $targetRef "base.map") }}
  {{- end }}
{{- end }}
