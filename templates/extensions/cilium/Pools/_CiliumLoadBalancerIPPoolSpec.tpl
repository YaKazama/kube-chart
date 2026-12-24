{{- /*
  渲染 CiliumLoadBalancerIPPool spec 字段片段。

  行为 (按 CRD schema 字段顺序):
    - allowFirstLastIPs (string, 可选): 枚举 Yes、No，非空时归一化为官方拼写并输出。
    - blocks (CiliumLoadBalancerIPPoolIPBlock array, 可选): 元素可为原生对象或抽象 string，逐元素委托 cilium.definitions.loadBalancerIPPoolIPBlock。
    - disabled (boolean, 可选): 显式值按小写 true/false 输出。
    - serviceSelector (LabelSelector, 可选): 委托 definitions.labelSelector。

  边界:
    - 只输出 spec 字段片段，不输出 spec 外层键。
    - 未知字段忽略；未定义默认值不注入；空集合按未设置省略。
    - 枚举非法、元素类型非法或下游解析失败时中断渲染；本模板失败消息使用 [cilium.loadBalancerIPPoolSpec] 前缀。
    - 委托 base.*、base.env 与 definitions.* 时保留其自身前缀。

  入参: CiliumLoadBalancerIPPool 上下文 map。

  返回值: CiliumLoadBalancerIPPoolSpec 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "cilium.loadBalancerIPPoolSpec" (dict "allowFirstLastIPs" "no" "disabled" false) }}
*/ -}}
{{- define "cilium.loadBalancerIPPoolSpec" -}}
  {{- $allowFirstLastIPsAllows := list "Yes" "No" }}

  {{- /* allowFirstLastIPs（string, 可选）: 是否允许使用每个 CIDR 的首尾 IP。 */ -}}
  {{- $allowFirstLastIPs := include "base.string.normalize" (include "base.get" (list . "allowFirstLastIPs")) | trim }}
  {{- if $allowFirstLastIPs }}
    {{- if not (has (lower $allowFirstLastIPs) (list "yes" "no")) }}
      {{- fail (printf "[cilium.loadBalancerIPPoolSpec] allowFirstLastIPs: must be one of Yes, No, got '%s'" $allowFirstLastIPs) }}
    {{- end }}
    {{- $allowFirstLastIPs = include "base.string.enum" (list $allowFirstLastIPs $allowFirstLastIPsAllows) }}
    {{- include "base.field" (list "allowFirstLastIPs" $allowFirstLastIPs "quote" $allowFirstLastIPsAllows) }}
  {{- end }}

  {{- /* blocks（CiliumLoadBalancerIPPoolIPBlock array, 可选）: 分配地址块数组。 */ -}}
  {{- $_blocksParsed := include "base.get" (list . "blocks") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_blocksParsed) "true" }}
    {{- fail "[cilium.loadBalancerIPPoolSpec] blocks: must be array type" }}
  {{- end }}
  {{- $blocks := list }}
  {{- range $index, $_block := $_blocksParsed }}
    {{- if not (or (kindIs "map" $_block) (kindIs "string" $_block)) }}
      {{- fail (printf "[cilium.loadBalancerIPPoolSpec] blocks[%d]: must be object or string type, got '%s'" $index (kindOf $_block)) }}
    {{- end }}
    {{- $_blockParsed := include "cilium.definitions.loadBalancerIPPoolIPBlock" $_block | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_blockParsed) "true" }}
      {{- fail (printf "[cilium.loadBalancerIPPoolSpec] blocks[%d]: cilium.definitions.loadBalancerIPPoolIPBlock returned invalid YAML" $index) }}
    {{- end }}
    {{- if $_blockParsed }}
      {{- $blocks = mustAppend $blocks $_blockParsed }}
    {{- end }}
  {{- end }}
  {{- if $blocks }}
    {{- include "base.field" (list "blocks" $blocks "base.slice") }}
  {{- end }}

  {{- /* disabled（boolean, 可选）: 是否停止从该池分配新 IP。 */ -}}
  {{- $disabled := include "base.scalar.bool" (include "base.get" (list . "disabled") | trim) }}
  {{- if $disabled }}
    {{- include "base.field" (list "disabled" $disabled "base.bool") }}
  {{- end }}

  {{- /* serviceSelector（LabelSelector, 可选）: 限定可从此池获取 IP 的服务。 */ -}}
  {{- $_serviceSelectorParsed := include "base.get" (list . "serviceSelector") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_serviceSelectorParsed) "true" }}
    {{- fail "[cilium.loadBalancerIPPoolSpec] serviceSelector: must be object type" }}
  {{- end }}
  {{- if $_serviceSelectorParsed }}
    {{- $_serviceSelector := include "definitions.labelSelector" $_serviceSelectorParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_serviceSelector) "true" }}
      {{- fail "[cilium.loadBalancerIPPoolSpec] serviceSelector: definitions.labelSelector returned invalid YAML" }}
    {{- end }}
    {{- if $_serviceSelector }}
      {{- include "base.field" (list "serviceSelector" $_serviceSelector "base.map") }}
    {{- else }}
      {{- fail "[cilium.loadBalancerIPPoolSpec] serviceSelector: definitions.labelSelector returned empty output" }}
    {{- end }}
  {{- end }}
{{- end }}
