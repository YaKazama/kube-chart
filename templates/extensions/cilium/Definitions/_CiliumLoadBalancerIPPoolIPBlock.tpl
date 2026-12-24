{{- /*
  渲染 CiliumLoadBalancerIPPoolIPBlock 字段片段。

  行为 (按 CRD schema 字段顺序):
    - cidr (string, 可选): CIDR 地址块，委托 base.net.cidr 校验并归一化。
    - start (string, 可选): 分配起始 IP 地址，校验为 IPv4 或 IPv6。
    - stop (string, 可选): 分配结束 IP 地址，校验为 IPv4 或 IPv6。

  边界:
    - 入参可为原生对象或 blocks 抽象 string；抽象 string 按 [cidr] [start] [stop] 解析，cidr 必填。
    - 只输出当前块字段片段，不输出数组外层结构；未知字段忽略；无有效字段时输出空字符串。
    - 抽象 string 不匹配或 IP/CIDR 非法时中断渲染；本模板失败消息使用 [cilium.definitions.loadBalancerIPPoolIPBlock] 前缀。
    - 委托 base.get、base.field、base.net.cidr 与 base.env 时保留其自身前缀。

  入参: 原生 CiliumLoadBalancerIPPoolIPBlock map，或 blocks 抽象 string。

  返回值: CiliumLoadBalancerIPPoolIPBlock 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "cilium.definitions.loadBalancerIPPoolIPBlock" (dict "cidr" "192.168.2.0/24") }}
    {{- include "cilium.definitions.loadBalancerIPPoolIPBlock" "192.168.3.0/24 192.168.3.10 192.168.3.20" }}
*/ -}}
{{- define "cilium.definitions.loadBalancerIPPoolIPBlock" -}}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $cidr := "" }}
  {{- $start := "" }}
  {{- $stop := "" }}

  {{- if kindIs "string" . }}
    {{- $_shorthand := trim . }}
    {{- if not (mustRegexMatch $const.CILIUM.LB_IP_POOL.BLOCK $_shorthand) }}
      {{- fail (printf "[cilium.definitions.loadBalancerIPPoolIPBlock] value: '%s' does not match '[cidr] [start] [stop]'" $_shorthand) }}
    {{- end }}
    {{- $cidr = mustRegexReplaceAll $const.CILIUM.LB_IP_POOL.BLOCK $_shorthand "$1" | trim }}
    {{- $start = mustRegexReplaceAll $const.CILIUM.LB_IP_POOL.BLOCK $_shorthand "$2" | trim }}
    {{- $stop = mustRegexReplaceAll $const.CILIUM.LB_IP_POOL.BLOCK $_shorthand "$3" | trim }}

  {{- else if kindIs "map" . }}
    {{- $cidr = include "base.string.normalize" (include "base.get" (list . "cidr")) | trim }}
    {{- $start = include "base.string.normalize" (include "base.get" (list . "start")) | trim }}
    {{- $stop = include "base.string.normalize" (include "base.get" (list . "stop")) | trim }}

  {{- else }}
    {{- fail (printf "[cilium.definitions.loadBalancerIPPoolIPBlock] value: must be object or string type, got '%s'" (kindOf .)) }}
  {{- end }}

  {{- /* cidr（string, 可选）: CIDR 地址块。 */ -}}
  {{- if $cidr }}
    {{- $cidr = include "base.net.cidr" $cidr }}
    {{- include "base.field" (list "cidr" $cidr) }}
  {{- end }}

  {{- /* start（string, 可选）: 分配起始 IP 地址。 */ -}}
  {{- if $start }}
    {{- if not (or (mustRegexMatch $const.NET.IPV4 $start) (mustRegexMatch $const.NET.IPV6 $start)) }}
      {{- fail (printf "[cilium.definitions.loadBalancerIPPoolIPBlock] start: invalid IP address '%s'" $start) }}
    {{- end }}
    {{- include "base.field" (list "start" $start) }}
  {{- end }}

  {{- /* stop（string, 可选）: 分配结束 IP 地址。 */ -}}
  {{- if $stop }}
    {{- if not (or (mustRegexMatch $const.NET.IPV4 $stop) (mustRegexMatch $const.NET.IPV6 $stop)) }}
      {{- fail (printf "[cilium.definitions.loadBalancerIPPoolIPBlock] stop: invalid IP address '%s'" $stop) }}
    {{- end }}
    {{- include "base.field" (list "stop" $stop) }}
  {{- end }}
{{- end }}
